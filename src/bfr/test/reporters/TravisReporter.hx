package bfr.test.reporters;

import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.reporters.ConsoleColor;
import bfr.test.runner.TestRunner.TestRunResult;

/**
 * Travis CI compatible reporter format
 * Provides clean, structured output suitable for CI environments
 */
class TravisReporter implements Reporter {
	final useColors:Bool;
	final verbose:Bool;
	var currentSuite:String = "";
	var suiteStartTime:Float = 0;

	public function new(useColors:Bool = false, verbose:Bool = false) {
		this.useColors = useColors;
		this.verbose = verbose;
	}

	public function onTestRunStart(totalSuites:Int):Void {
		println('travis_fold:start:test_run');
		println('Running ${totalSuites} test suite(s)');
		println('travis_fold:end:test_run');
	}

	public function onTestSuiteStart(suiteName:String, totalTests:Int):Void {
		currentSuite = suiteName;
		suiteStartTime = haxe.Timer.stamp() * 1000;

		println('travis_fold:start:suite_${sanitizeName(suiteName)}');
		println('${suiteName}: ${totalTests} test(s)');

		if (!verbose) {
			println('travis_fold:end:suite_${sanitizeName(suiteName)}');
		}
	}

	public function onTestComplete(result:TestResult):Void {
		var status = getStatusText(result.status);
		var duration = formatDuration(result.durationMs);

		if (verbose || result.status != TestStatus.Passed) {
			var line = '  ${status} ${result.name} ${duration}';
			println(color(line, getStatusColor(result.status)));

			if (result.message.length > 0) {
				var indentedMessage = result.message.split('\n').map(l -> '    ${l}').join('\n');
				println(color(indentedMessage, getStatusColor(result.status)));
			}
		} else {
			print('.');
		}
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		if (!verbose) {
			println(''); // Newline after dots
		} else {
			println('travis_fold:end:suite_${sanitizeName(suiteName)}');
		}

		var duration = haxe.Timer.stamp() * 1000 - suiteStartTime;
		println('${suiteName} completed in ${formatDuration(duration)}');
	}

	public function onTestRunComplete(result:TestRunResult):Void {
		println('travis_fold:start:test_summary');
		println('');
		println('Test Summary:');
		println('  Total: ${result.total}');

		if (result.passed > 0) {
			println(color('  Passed: ${result.passed}', GREEN));
		}

		if (result.failed > 0) {
			println(color('  Failed: ${result.failed}', RED));
		}

		if (result.errors > 0) {
			println(color('  Errors: ${result.errors}', RED));
		}

		if (result.skipped > 0) {
			println(color('  Skipped: ${result.skipped}', YELLOW));
		}

		println('  Duration: ${formatDuration(result.totalDuration)}');
		println('');

		if (result.isSuccess()) {
			println(color('All tests passed!', GREEN));
		} else {
			println(color('Some tests failed', RED));
		}

		println('travis_fold:end:test_summary');
	}

	function getStatusText(status:TestStatus):String {
		return switch (status) {
			case Passed: "PASS";
			case Failed: "FAIL";
			case Error: "ERROR";
			case Skipped: "SKIP";
			case Timeout: "TIMEOUT";
			case _: "UNKNOWN";
		};
	}

	function getStatusColor(status:TestStatus):ConsoleColor {
		return switch (status) {
			case Passed: GREEN;
			case Failed: RED;
			case Error: RED;
			case Skipped: YELLOW;
			case Timeout: RED;
			case _: GRAY;
		};
	}

	function formatDuration(ms:Float):String {
		if (ms < 1) {
			return '(<1ms)';
		} else if (ms < 1000) {
			return '(${Math.round(ms)}ms)';
		} else {
			return '(${Math.round(ms / 1000 * 100) / 100}s)';
		}
	}

	function sanitizeName(name:String):String {
		return ~/[^a-zA-Z0-9_]/g.replace(name, '_');
	}

	function color(text:String, color:ConsoleColor):String {
		if (!useColors)
			return text;

		var code = switch (color) {
			case RED: "\x1b[31m";
			case GREEN: "\x1b[32m";
			case YELLOW: "\x1b[33m";
			case BLUE: "\x1b[34m";
			case GRAY: "\x1b[90m";
			case BOLD: "\x1b[1m";
			case RESET: "\x1b[0m";
		};

		return '${code}${text}\x1b[0m';
	}

	function println(text:String):Void {
		Sys.println(text);
	}

	function print(text:String):Void {
		Sys.print(text);
	}
}
