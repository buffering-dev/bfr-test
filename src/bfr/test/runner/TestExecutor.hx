package bfr.test.runner;

import bfr.async.Promise;
import bfr.test.TestResult;
import bfr.test.annotations.TestInfo;
import bfr.test.execution.TestContext;
import bfr.test.execution.TestMethodInvoker;
import bfr.test.infrastructure.TestCoverageCollector;
import bfr.test.infrastructure.TestTimeoutManager;
import bfr.test.infrastructure.TimeoutHandle;
import bfr.test.results.TestErrorHandler;
import bfr.test.results.TestResultBuilder;

/**
 * Orchestrates test execution by coordinating specialized components
 */
class TestExecutor {
	final methodInvoker:TestMethodInvoker;
	final timeoutManager:TestTimeoutManager;
	final resultBuilder:TestResultBuilder;
	final errorHandler:TestErrorHandler;

	public final platformName:String;

	public function new(platformName:String, coverageEnabled:Bool = false) {
		this.platformName = platformName;
		this.methodInvoker = new TestMethodInvoker();
		this.timeoutManager = new TestTimeoutManager();
		final coverageCollector = new TestCoverageCollector(coverageEnabled);
		this.resultBuilder = new TestResultBuilder(platformName, coverageCollector);
		this.errorHandler = new TestErrorHandler(resultBuilder);
	}

	/**
	 * Execute a synchronous test method
	 */
	public function executeSync(testInstance:Dynamic, testInfo:TestInfo, context:DefaultTestContext):TestResult {
		final startTime = haxe.Timer.stamp() * 1000;

		if (context.isTestSkipped()) {
			return resultBuilder.createSkippedResult(testInfo, startTime, context.getSkipReason());
		}

		final testMethod = methodInvoker.resolveMethod(testInstance, testInfo);
		if (testMethod == null) {
			return resultBuilder.createErrorResult(testInfo, startTime, 'Test method ${testInfo.methodName} not found');
		}

		try {
			methodInvoker.invokeMethod(testInstance, testMethod);

			if (context.isTestFailed()) {
				return resultBuilder.createFailureResult(testInfo, startTime, context.getFailureMessage());
			}

			return resultBuilder.createPassedResult(testInfo, startTime);
		} catch (e:Dynamic) {
			return errorHandler.handleException(e, testInfo, startTime);
		}
	}

	/**
	 * Execute an asynchronous test method
	 */
	public function executeAsync(testInstance:Dynamic, testInfo:TestInfo, context:DefaultTestContext):Promise<TestResult> {
		final startTime = haxe.Timer.stamp() * 1000;
		final promise = new Promise<TestResult>();

		if (context.isTestSkipped()) {
			promise.fulfil(resultBuilder.createSkippedResult(testInfo, startTime, context.getSkipReason()));
			return promise;
		}

		final testMethod = methodInvoker.resolveMethod(testInstance, testInfo);
		if (testMethod == null) {
			promise.fulfil(resultBuilder.createErrorResult(testInfo, startTime, 'Test method ${testInfo.methodName} not found'));
			return promise;
		}

		final timeoutHandle = timeoutManager.setupTimeout(promise, testInfo, startTime, context.getTimeout(), resultBuilder);

		try {
			final result = methodInvoker.invokeMethod(testInstance, testMethod);
			handleAsyncResult(promise, result, testInfo, startTime, context, timeoutHandle);
		} catch (e:Dynamic) {
			timeoutManager.clearTimeout(timeoutHandle);
			promise.fulfil(errorHandler.handleException(e, testInfo, startTime));
		}

		return promise;
	}

	function handleAsyncResult(promise:Promise<TestResult>, result:Dynamic, testInfo:TestInfo, startTime:Float, context:DefaultTestContext,
			timeoutHandle:TimeoutHandle):Void {
		if (Std.isOfType(result, Promise)) {
			handlePromiseResult(promise, cast result, testInfo, startTime, context, timeoutHandle);
		} else {
			handleSyncResult(promise, testInfo, startTime, context, timeoutHandle);
		}
	}

	function handlePromiseResult(promise:Promise<TestResult>, resultPromise:Promise<Dynamic>, testInfo:TestInfo, startTime:Float, context:DefaultTestContext,
			timeoutHandle:TimeoutHandle):Void {
		resultPromise.then((_) -> {
			timeoutManager.clearTimeout(timeoutHandle);
			finalizeAsyncResult(promise, testInfo, startTime, context);
			return null;
		}).recover((error) -> {
			timeoutManager.clearTimeout(timeoutHandle);
			final errorInfo = errorHandler.handleAsyncError(error);
			promise.fulfil(resultBuilder.createResult(testInfo, errorInfo.status, startTime, errorInfo.message, errorInfo.stackTrace));
			return null;
		});
	}

	function handleSyncResult(promise:Promise<TestResult>, testInfo:TestInfo, startTime:Float, context:DefaultTestContext, timeoutHandle:TimeoutHandle):Void {
		timeoutManager.clearTimeout(timeoutHandle);
		finalizeAsyncResult(promise, testInfo, startTime, context);
	}

	function finalizeAsyncResult(promise:Promise<TestResult>, testInfo:TestInfo, startTime:Float, context:DefaultTestContext):Void {
		if (context.isTestFailed()) {
			promise.fulfil(resultBuilder.createFailureResult(testInfo, startTime, context.getFailureMessage()));
		} else {
			promise.fulfil(resultBuilder.createPassedResult(testInfo, startTime));
		}
	}
}
