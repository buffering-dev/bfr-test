package bfr.test.infrastructure.reporters;

import bfr.test.application.ports.Ports;
import bfr.test.core.domain.TestConfiguration;
import bfr.test.core.domain.TestResult;

/**
 * Console reporter that outputs test results to the console with colors and formatting.
 */
class ConsoleReporter implements IReporter {
	final config:TestConfiguration;
	final colors:Bool;

	private var currentSuite:String;
	private var testCount:Int = 0;
	private var startTime:Float;

	public function new(config:TestConfiguration) {
		this.config = config;
		this.colors = config.reporting.colorOutput && isColorSupported();
	}

	public function getName():String {
		return "ConsoleReporter";
	}

	public function onTestRunStart(totalSuites:Int):Void {
		startTime = haxe.Timer.stamp() * 1000;

		if (config.verbose) {
			printLine("");
			printLine(formatHeader("BFR-TEST STARTING"));
			printLine('Platform: ${config.platform.name}');
			printLine('Test Suites: ${totalSuites}');
			printLine('Configuration: ${config.verbose ? "verbose" : "quiet"}, ${config.parallel ? "parallel" : "sequential"}');
			printLine("");
		}
	}

	public function onTestSuiteStart(suiteName:String, testCount:Int):Void {
		currentSuite = suiteName;

		if (config.verbose) {
			printLine(formatSuiteHeader(suiteName, testCount));
		} else {
			printSameLine('${suiteName}: ');
		}
	}

	public function onTestComplete(result:TestResult):Void {
		testCount++;

		if (config.verbose) {
			printTestResult(result);
		} else {
			printTestSymbol(result);
		}
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		if (!config.verbose) {
			printLine(""); // New line after symbols
		}
	}

	public function onTestRunComplete(runResult:Dynamic):Void {
		var summary:ExecutionSummary = cast runResult;
		var endTime = haxe.Timer.stamp() * 1000;
		var totalDuration = endTime - startTime;

		printLine("");
		printLine(formatHeader("TEST RESULTS"));

		// Summary statistics
		printLine('Tests: ${summary.totalTests}');
		printLine('${formatResult("Passed", summary.passedTests, "green")}');

		if (summary.failedTests > 0) {
			printLine('${formatResult("Failed", summary.failedTests, "red")}');
		}

		if (summary.errorTests > 0) {
			printLine('${formatResult("Errors", summary.errorTests, "red")}');
		}

		if (summary.skippedTests > 0) {
			printLine('${formatResult("Skipped", summary.skippedTests, "yellow")}');
		}

		printLine('Duration: ${formatDuration(totalDuration)}');

		// Coverage information
		if (summary.coverage != null) {
			printLine("");
			printLine("Coverage:");
			printLine('  Lines: ${summary.coverage.linesCovered}/${summary.coverage.totalLines} (${Math.round(summary.coverage.percentage * 10) / 10}%)');
			printLine('  Branches: ${summary.coverage.branchesCovered}/${summary.coverage.totalBranches}');
		}

		// Final status
		printLine("");
		if (summary.isSuccess()) {
			printLine(formatSuccess("✓ All tests passed!"));
		} else {
			printLine(formatError("✗ Some tests failed"));
		}
	}

	private function printTestResult(result:TestResult):Void {
		var symbol = getTestSymbol(result);
		var status = getTestStatus(result);
		var duration = formatDuration(result.duration.milliseconds);

		var line = '  ${symbol} ${result.testId.methodName} (${duration})';

		if (result.isFailure() || result.isError()) {
			printLine(formatError(line));

			// Print failure details
			var failureMessage = result.getFailureMessage();
			if (failureMessage != null) {
				var indentedMessage = failureMessage.split("\n").map(l -> "    " + l).join("\n");
				printLine(formatError(indentedMessage));
			}
		} else if (result.isSkipped()) {
			printLine(formatWarning(line));
		} else {
			printLine(formatSuccess(line));
		}
	}

	private function printTestSymbol(result:TestResult):Void {
		var symbol = getTestSymbol(result);
		var coloredSymbol = switch (result.outcome) {
			case Passed: formatSuccess(symbol);
			case Failed | Error | Timeout: formatError(symbol);
			case Skipped: formatWarning(symbol);
		};
		printSameLine(coloredSymbol);
	}

	private function getTestSymbol(result:TestResult):String {
		return switch (result.outcome) {
			case Passed: "✓";
			case Failed: "✗";
			case Error | Timeout: "⚠";
			case Skipped: "○";
		};
	}

	private function getTestStatus(result:TestResult):String {
		return switch (result.outcome) {
			case Passed: "PASS";
			case Failed: "FAIL";
			case Error: "ERROR";
			case Timeout: "TIMEOUT";
			case Skipped: "SKIP";
		};
	}

	private function formatHeader(text:String):String {
		var line = "=".rep(text.length + 4);
		return '${line}\n  ${text}\n${line}';
	}

	private function formatSuiteHeader(suiteName:String, testCount:Int):String {
		return formatBold('${suiteName} (${testCount} tests)');
	}

	private function formatResult(label:String, count:Int, color:String):String {
		var text = '${label}: ${count}';
		return colors ? colorize(text, color) : text;
	}

	private function formatSuccess(text:String):String {
		return colors ? colorize(text, "green") : text;
	}

	private function formatError(text:String):String {
		return colors ? colorize(text, "red") : text;
	}

	private function formatWarning(text:String):String {
		return colors ? colorize(text, "yellow") : text;
	}

	private function formatBold(text:String):String {
		return colors ? colorize(text, "bold") : text;
	}

	private function formatDuration(milliseconds:Float):String {
		if (milliseconds < 1000) {
			return '${Math.round(milliseconds)}ms';
		} else {
			return '${Math.round(milliseconds / 100) / 10}s';
		}
	}

	private function colorize(text:String, color:String):String {
		if (!colors)
			return text;

		var code = switch (color) {
			case "red": "\x1b[31m";
			case "green": "\x1b[32m";
			case "yellow": "\x1b[33m";
			case "blue": "\x1b[34m";
			case "magenta": "\x1b[35m";
			case "cyan": "\x1b[36m";
			case "bold": "\x1b[1m";
			case _: "";
		};

		return code + text + "\x1b[0m";
	}

	private function isColorSupported():Bool {
		#if sys
		// Check if we're in a TTY and colors are supported
		return Sys.getEnv("TERM") != null && Sys.getEnv("NO_COLOR") == null;
		#elseif nodejs
		try {
			var tty = untyped require('tty');
			return untyped tty.isatty(process.stdout.fd) && process.env.NO_COLOR == null;
		} catch (e:Dynamic) {
			return false;
		}
		#else
		return false;
		#end
	}

	private function printLine(text:String):Void {
		#if sys
		Sys.println(text);
		#elseif js
		untyped console.log(text);
		#else
		trace(text);
		#end
	}

	private function printSameLine(text:String):Void {
		#if sys
		Sys.print(text);
		#elseif js
		untyped process.stdout.write(text);
		#else
		trace(text);
		#end
	}
}

// String extension for repeat function
private class StringExtensions {
	public static function rep(s:String, times:Int):String {
		var result = "";
		for (i in 0...times) {
			result += s;
		}
		return result;
	}
}

/**
 * JSON reporter that outputs structured test results.
 */
class JsonReporter implements IReporter {
	final config:TestConfiguration;
	final results:Array<Dynamic> = [];

	private var startTime:Float;
	private var runData:Dynamic;

	public function new(config:TestConfiguration) {
		this.config = config;
	}

	public function getName():String {
		return "JsonReporter";
	}

	public function onTestRunStart(totalSuites:Int):Void {
		startTime = haxe.Timer.stamp() * 1000;
		runData = {
			framework: "bfr-test",
			version: "1.0.0",
			platform: config.platform.name,
			startTime: startTime,
			totalSuites: totalSuites,
			configuration: {
				verbose: config.verbose,
				parallel: config.parallel,
				timeout: config.timeoutMs,
				failFast: config.failFast
			}
		};
	}

	public function onTestSuiteStart(suiteName:String, testCount:Int):Void {
		// Suite information will be included in individual test results
	}

	public function onTestComplete(result:TestResult):Void {
		var testData = {
			id: result.testId.fullName,
			suite: result.testId.suiteName,
			name: result.testId.methodName,
			status: result.outcome.getName(),
			duration: result.duration.milliseconds,
			timestamp: result.timestamp,
			platform: result.executionContext.platformName
		};

		// Add failure information if applicable
		if (result.isFailure() || result.isError()) {
			var failureMessage = result.getFailureMessage();
			if (failureMessage != null) {
				Reflect.setField(testData, "failureMessage", failureMessage);
			}

			// Add evidence details
			var evidence = [];
			for (evidenceItem in result.evidence) {
				switch (evidenceItem) {
					case Assertion(expected, actual, operator, message):
						evidence.push({
							type: "assertion",
							expected: expected,
							actual: actual,
							operator:operator,
							message: message
						});
					case Failure(message, stackTrace):
						evidence.push({
							type: "failure",
							message: message,
							stackTrace: stackTrace
						});
					case Error(error):
						evidence.push({
							type: "error",
							error: Std.string(error)
						});
					case _:
						// Other evidence types
				}
			}

			if (evidence.length > 0) {
				Reflect.setField(testData, "evidence", evidence);
			}
		}

		results.push(testData);
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		// No action needed
	}

	public function onTestRunComplete(runResult:Dynamic):Void {
		var summary:ExecutionSummary = cast runResult;
		var endTime = haxe.Timer.stamp() * 1000;

		var finalReport = {
			run: runData,
			summary: {
				totalTests: summary.totalTests,
				passed: summary.passedTests,
				failed: summary.failedTests,
				errors: summary.errorTests,
				skipped: summary.skippedTests,
				success: summary.isSuccess(),
				duration: endTime - startTime,
				endTime: endTime
			},
			tests: results
		};

		// Add coverage if available
		if (summary.coverage != null) {
			Reflect.setField(finalReport.summary, "coverage", {
				linesCovered: summary.coverage.linesCovered,
				totalLines: summary.coverage.totalLines,
				branchesCovered: summary.coverage.branchesCovered,
				totalBranches: summary.coverage.totalBranches,
				percentage: summary.coverage.percentage
			});
		}

		var jsonString = haxe.Json.stringify(finalReport, null, "  ");
		outputJson(jsonString);
	}

	private function outputJson(jsonString:String):Void {
		var outputPath = config.reporting.outputDirectory + "/test-results.json";

		#if sys
		try {
			// Ensure output directory exists
			var dir = haxe.io.Path.directory(outputPath);
			if (!sys.FileSystem.exists(dir)) {
				sys.FileSystem.createDirectory(dir);
			}

			sys.io.File.saveContent(outputPath, jsonString);
			if (config.verbose) {
				Sys.println('JSON report saved to: ${outputPath}');
			}
		} catch (e:Dynamic) {
			// Fallback to console output
			Sys.println(jsonString);
		}
		#else
		// Output to console for non-sys targets
		#if js
		untyped console.log(jsonString);
		#else
		trace(jsonString);
		#end
		#end
	}
}
