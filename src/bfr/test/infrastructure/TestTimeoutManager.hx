package bfr.test.infrastructure;

import bfr.async.Promise;
import bfr.test.TestResult;
import bfr.test.annotations.TestInfo;
import bfr.test.results.TestResultBuilder;

/**
 * Manages test execution timeouts
 */
class TestTimeoutManager {
	public function new() {}

	public function setupTimeout(promise:Promise<TestResult>, testInfo:TestInfo, startTime:Float, timeoutMs:Float,
			resultBuilder:TestResultBuilder):TimeoutHandle {
		var isCleared = false;
		haxe.Timer.delay(() -> {
			if (!isCleared) {
				promise.fulfil(resultBuilder.createTimeoutResult(testInfo, startTime, timeoutMs));
			}
		}, Std.int(timeoutMs));

		return () -> {
			isCleared = true;
		};
	}

	public function clearTimeout(timeoutHandle:TimeoutHandle):Void {
		timeoutHandle();
	}
}
