package bfr.test.runner;

import bfr.async.Promise;
import bfr.test.TestCoverage;
import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.annotations.TestInfo;
import bfr.test.assertions.AssertionError;
import bfr.test.runner.TestContext;

/**
 * Executes individual tests and produces results
 */
class TestExecutor {
	public final platformName:String;

	final coverageEnabled:Bool;

	public function new(platformName:String, coverageEnabled:Bool = false) {
		this.platformName = platformName;
		this.coverageEnabled = coverageEnabled;
	}

	/**
	 * Execute a synchronous test method
	 */
	public function executeSync(testInstance:Dynamic, testInfo:TestInfo, context:DefaultTestContext):TestResult {
		var startTime = haxe.Timer.stamp() * 1000;

		try {
			if (context.isTestSkipped()) {
				return createResult(testInfo, TestStatus.Skipped, startTime, context.getSkipReason());
			}

			var method = Reflect.field(testInstance, testInfo.methodName);
			if (method == null) {
				return createResult(testInfo, TestStatus.Error, startTime, 'Test method ${testInfo.methodName} not found');
			}

			// Execute the test method
			Reflect.callMethod(testInstance, method, []);

			if (context.isTestFailed()) {
				return createResult(testInfo, TestStatus.Failed, startTime, context.getFailureMessage());
			}

			return createResult(testInfo, TestStatus.Passed, startTime);
		} catch (e:AssertionError) {
			return createResult(testInfo, TestStatus.Failed, startTime, e.toString(), haxe.CallStack.toString(haxe.CallStack.exceptionStack()));
		} catch (e:haxe.Exception) {
			return createResult(testInfo, TestStatus.Error, startTime, e.toString(), haxe.CallStack.toString(haxe.CallStack.exceptionStack()));
		}
	}

	/**
	 * Execute an asynchronous test method
	 */
	public function executeAsync(testInstance:Dynamic, testInfo:TestInfo, context:DefaultTestContext):Promise<TestResult> {
		var startTime = haxe.Timer.stamp() * 1000;

		// Create a promise manually since bfr.async doesn't have Promise constructor that takes a function
		var promise = new Promise<TestResult>();

		if (context.isTestSkipped()) {
			promise.fulfil(createResult(testInfo, TestStatus.Skipped, startTime, context.getSkipReason()));
			return promise;
		}

		try {
			var method = Reflect.field(testInstance, testInfo.methodName);
			if (method == null) {
				promise.fulfil(createResult(testInfo, TestStatus.Error, startTime, 'Test method ${testInfo.methodName} not found'));
				return promise;
			}

			// Set up timeout
			var timeoutId = haxe.Timer.delay(() -> {
				promise.fulfil(createResult(testInfo, TestStatus.Timeout, startTime, 'Test timed out after ${context.getTimeout()}ms'));
			}, Std.int(context.getTimeout()));

			// Execute the test method
			var result = Reflect.callMethod(testInstance, method, []);

			// Handle Promise return type
			if (Std.isOfType(result, Promise)) {
				var resultPromise:Promise<Dynamic> = cast result;
				resultPromise.then((_) -> {
					haxe.Timer.delay(() -> {}, 0); // Clear timeout
					if (context.isTestFailed()) {
						promise.fulfil(createResult(testInfo, TestStatus.Failed, startTime, context.getFailureMessage()));
					} else {
						promise.fulfil(createResult(testInfo, TestStatus.Passed, startTime));
					}
					return null;
				}).recover((error) -> {
					haxe.Timer.delay(() -> {}, 0); // Clear timeout
					var errorMsg = Std.isOfType(error, AssertionError) ? error.toString() : Std.string(error);
					var status = Std.isOfType(error, AssertionError) ? TestStatus.Failed : TestStatus.Error;
					promise.fulfil(createResult(testInfo, status, startTime, errorMsg, getStackTrace()));
					return null; // recover expects a return value
				});
			} else {
				haxe.Timer.delay(() -> {}, 0); // Clear timeout
				if (context.isTestFailed()) {
					promise.fulfil(createResult(testInfo, TestStatus.Failed, startTime, context.getFailureMessage()));
				} else {
					promise.fulfil(createResult(testInfo, TestStatus.Passed, startTime));
				}
			}
		} catch (e:AssertionError) {
			haxe.Timer.delay(() -> {}, 0); // Clear timeout
			promise.fulfil(createResult(testInfo, TestStatus.Failed, startTime, e.toString(), haxe.CallStack.toString(haxe.CallStack.exceptionStack())));
		} catch (e:haxe.Exception) {
			haxe.Timer.delay(() -> {}, 0); // Clear timeout
			promise.fulfil(createResult(testInfo, TestStatus.Error, startTime, e.toString(), haxe.CallStack.toString(haxe.CallStack.exceptionStack())));
		}

		return promise;
	}

	function createResult(testInfo:TestInfo, status:TestStatus, startTime:Float, ?message:String, ?stackTrace:String):TestResult {
		var endTime = haxe.Timer.stamp() * 1000;
		var duration = endTime - startTime;

		var coverage = coverageEnabled ? collectCoverage() : null;

		return new TestResult(testInfo.getFullName(), status, duration, platformName, testInfo.tags, message, stackTrace, coverage, startTime, endTime);
	}

	function collectCoverage():TestCoverage {
		// Placeholder for coverage collection
		// This would be implemented using compile-time instrumentation
		return new TestCoverage();
	}

	function getStackTrace():String {
		return haxe.CallStack.toString(haxe.CallStack.callStack());
	}
}
