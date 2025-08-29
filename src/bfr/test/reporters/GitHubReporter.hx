package bfr.test.reporters;

import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.reporters.ConsoleColor;
import bfr.test.runner.TestRunner.TestRunResult;

/**
	GitHub Actions compatible reporter format
	Uses GitHub Actions workflow commands for annotations and grouping
**/
class GitHubReporter implements Reporter {
	final useColors:Bool;
	final verbose:Bool;
	var currentSuite:String = "";
	var suiteStartTime:Float = 0;

	public function new(useColors:Bool = false, verbose:Bool = false) {
		this.useColors = useColors;
		this.verbose = verbose;
	}

	public function onTestRunStart(totalSuites:Int):Void {
		println('::group::Test Run Starting');
		println('Running ${totalSuites} test suite(s)');
		println('::endgroup::');
	}

	public function onTestSuiteStart(suiteName:String, totalTests:Int):Void {
		currentSuite = suiteName;
		suiteStartTime = haxe.Timer.stamp() * 1000;

		println('::group::${suiteName}');
		println('Running ${totalTests} test(s) in ${suiteName}');
	}

	public function onTestComplete(result:TestResult):Void {
		final status = getStatusText(result.status);
		final duration = formatDuration(result.durationMs);

		createGitHubAnnotation(result);
		outputTestResult(result, status, duration);
	}

	function createGitHubAnnotation(result:TestResult):Void {
		switch (result.status) {
			case Failed:
				final message = result.message.length > 0 ? result.message : "Test failed";
				println('::error title=Test Failed::${currentSuite}::${result.name} - ${message}');
			case Error:
				final message = result.message.length > 0 ? result.message : "Test error";
				println('::error title=Test Error::${currentSuite}::${result.name} - ${message}');
			case Timeout:
				println('::error title=Test Timeout::${currentSuite}::${result.name} - Test timed out');
			case Skipped:
				if (result.message.length > 0) {
					println('::warning title=Test Skipped::${currentSuite}::${result.name} - ${result.message}');
				}
			case _:
		}
	}

	function outputTestResult(result:TestResult, status:String, duration:String):Void {
		if (verbose || result.status != TestStatus.Passed) {
			final line = '  ${status} ${result.name} ${duration}';
			println(color(line, getStatusColor(result.status)));

			if (result.message.length > 0) {
				final indentedMessage = result.message.split('\n').map(l -> '    ${l}').join('\n');
				println(color(indentedMessage, getStatusColor(result.status)));
			}
		} else {
			print('.');
		}
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		if (!verbose) {
			println(''); // Newline after dots
		}

		final duration = haxe.Timer.stamp() * 1000 - suiteStartTime;
		println('${suiteName} completed in ${formatDuration(duration)}');
		println('::endgroup::');
	}

	public function onTestRunComplete(result:TestRunResult):Void {
		println('::group::Test Summary');
		println('');

		outputGitHubActions(result);
		outputTestSummary(result);
		outputFinalStatus(result);

		println('::endgroup::');
	}

	function outputGitHubActions(result:TestRunResult):Void {
		println('::set-output name=total::${result.total}');
		println('::set-output name=passed::${result.passed}');
		println('::set-output name=failed::${result.failed}');
		println('::set-output name=errors::${result.errors}');
		println('::set-output name=skipped::${result.skipped}');
		println('::set-output name=success::${result.isSuccess()}');
		println('::set-output name=duration::${result.totalDuration}');
	}

	function outputTestSummary(result:TestRunResult):Void {
		println('Test Results:');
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
	}

	function outputFinalStatus(result:TestRunResult):Void {
		if (result.isSuccess()) {
			println(color('✅ All tests passed!', GREEN));
		} else {
			println(color('❌ Some tests failed', RED));
			println('::error::Test suite failed with ${result.failed} failed test(s) and ${result.errors} error(s)');
		}
	}

	function getStatusText(status:TestStatus):String {
		return switch (status) {
			case Passed: "✅ PASS";
			case Failed: "❌ FAIL";
			case Error: "⚠️ ERROR";
			case Skipped: "⏭️ SKIP";
			case Timeout: "⏱️ TIMEOUT";
			case _: "❓ UNKNOWN";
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

	function color(text:String, color:ConsoleColor):String {
		if (!useColors)
			return text;

		final code = switch (color) {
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
