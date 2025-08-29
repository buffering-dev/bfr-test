package bfr.test.reporters;

import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.runner.TestRunner.TestRunResult;

/**
 * Streams test results as newline-delimited JSON
 */
class JsonStreamReporter implements Reporter {
	final output:String->Void;

	public function new(?output:String->Void) {
		this.output = output != null ? output : Sys.println;
	}

	public function onTestRunStart(totalSuites:Int):Void {
		var json = haxe.Json.stringify({
			type: "run_start",
			totalSuites: totalSuites,
			timestamp: haxe.Timer.stamp()
		});
		output(json);
	}

	public function onTestSuiteStart(suiteName:String, totalTests:Int):Void {
		var json = haxe.Json.stringify({
			type: "suite_start",
			suite: suiteName,
			totalTests: totalTests,
			timestamp: haxe.Timer.stamp()
		});
		output(json);
	}

	public function onTestComplete(result:TestResult):Void {
		var json = haxe.Json.stringify({
			type: "test_result",
			result: result.toJson(),
			timestamp: haxe.Timer.stamp()
		});
		output(json);
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		var json = haxe.Json.stringify({
			type: "suite_complete",
			suite: suiteName,
			timestamp: haxe.Timer.stamp()
		});
		output(json);
	}

	public function onTestRunComplete(result:TestRunResult):Void {
		var json = haxe.Json.stringify({
			type: "run_complete",
			summary: {
				total: result.total,
				passed: result.passed,
				failed: result.failed,
				errors: result.errors,
				skipped: result.skipped,
				duration: result.totalDuration,
				success: result.isSuccess()
			},
			timestamp: haxe.Timer.stamp()
		});
		output(json);
	}
}
