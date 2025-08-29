package bfr.test.reporters;

import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.reporters.ConsoleColor;
import bfr.test.runner.TestRunner.TestRunResult;

/**
 * Human-readable console reporter with colors and progress
 */
class ConsoleReporter implements Reporter {
	final useColors:Bool;
	final verbose:Bool;
	var currentSuite:String = "";
	var testsInSuite:Int = 0;
	var completedInSuite:Int = 0;
	var dotsOnCurrentLine:Int = 0;

	public function new(useColors:Bool = true, verbose:Bool = false) {
		this.useColors = useColors;
		this.verbose = verbose;
	}

	public function onTestRunStart(totalSuites:Int):Void {
		println('Starting test run with ${totalSuites} suite(s)...\n');
	}

	public function onTestSuiteStart(suiteName:String, totalTests:Int):Void {
		currentSuite = suiteName;
		testsInSuite = totalTests;
		completedInSuite = 0;
		dotsOnCurrentLine = 0;

		println(color('╭─ ${suiteName}', BLUE));
		if (verbose) {
			println(color('│  Running ${totalTests} test(s)', GRAY));
		}
	}

	public function onTestComplete(result:TestResult):Void {
		completedInSuite++;

		var statusSymbol = getStatusSymbol(result.status);
		var statusColor = getStatusColor(result.status);
		var durationStr = formatDuration(result.durationMs);

		var line = '│  ${statusSymbol} ${result.name} ${durationStr}';

		if (verbose || result.status != TestStatus.Passed) {
			// If we have dots on the current line, add newline before detailed output
			if (dotsOnCurrentLine > 0) {
				println('');
				dotsOnCurrentLine = 0;
			}

			println(color(line, statusColor));

			if (result.message.length > 0) {
				var indentedMessage = result.message.split('\n').map(l -> '│    ${l}').join('\n');
				println(color(indentedMessage, statusColor));
			}
		} else {
			// Show progress dot for passed tests
			print(color('.', GREEN));
			dotsOnCurrentLine++;
			if (dotsOnCurrentLine % 50 == 0) {
				println('');
				dotsOnCurrentLine = 0;
			}
		}
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		if (!verbose && dotsOnCurrentLine > 0) {
			println(''); // Newline after progress dots
			dotsOnCurrentLine = 0;
		}
		println(color('╰─ ${suiteName} complete\n', BLUE));
	}

	public function onTestRunComplete(result:TestRunResult):Void {
		println('');
		println(color('═══ Test Results ═══', BOLD));
		println('');

		var totalColor = result.isSuccess() ? GREEN : RED;
		println(color('Total: ${result.total}', totalColor));

		if (result.passed > 0) {
			println(color('Passed: ${result.passed}', GREEN));
		}

		if (result.failed > 0) {
			println(color('Failed: ${result.failed}', RED));
		}

		if (result.errors > 0) {
			println(color('Errors: ${result.errors}', RED));
		}

		if (result.skipped > 0) {
			println(color('Skipped: ${result.skipped}', YELLOW));
		}

		println('');
		println('Duration: ${formatDuration(result.totalDuration)}');

		if (result.isSuccess()) {
			println(color('✓ All tests passed!', GREEN));
		} else {
			println(color('✗ Some tests failed', RED));
		}
	}

	function getStatusSymbol(status:TestStatus):String {
		return switch (status) {
			case Passed: "✓";
			case Failed: "✗";
			case Error: "⚠";
			case Skipped: "◦";
			case Timeout: "⏱";
			case _: "?";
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
