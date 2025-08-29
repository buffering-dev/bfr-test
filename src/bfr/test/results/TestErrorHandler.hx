package bfr.test.results;

import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.annotations.TestInfo;
import bfr.test.assertions.AssertionError;

/**
 * Handles test execution errors and converts them to appropriate statuses
 */
class TestErrorHandler {
	final resultBuilder:TestResultBuilder;

	public function new(resultBuilder:TestResultBuilder) {
		this.resultBuilder = resultBuilder;
	}

	public function handleException(e:Dynamic, testInfo:TestInfo, startTime:Float):TestResult {
		if (Std.isOfType(e, AssertionError)) {
			return resultBuilder.createFailureResult(testInfo, startTime, e.toString(), getExceptionStackTrace());
		} else if (Std.isOfType(e, haxe.Exception)) {
			return resultBuilder.createErrorResult(testInfo, startTime, e.toString(), getExceptionStackTrace());
		} else {
			return resultBuilder.createErrorResult(testInfo, startTime, Std.string(e), getStackTrace());
		}
	}

	public function handleAsyncError(error:Dynamic):{message:String, status:TestStatus, stackTrace:String} {
		final errorMsg = Std.isOfType(error, AssertionError) ? error.toString() : Std.string(error);
		final status = Std.isOfType(error, AssertionError) ? TestStatus.Failed : TestStatus.Error;
		return {message: errorMsg, status: status, stackTrace: getStackTrace()};
	}

	function getStackTrace():String {
		return haxe.CallStack.toString(haxe.CallStack.callStack());
	}

	function getExceptionStackTrace():String {
		return haxe.CallStack.toString(haxe.CallStack.exceptionStack());
	}
}
