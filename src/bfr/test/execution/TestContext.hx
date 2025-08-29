package bfr.test.execution;

import bfr.async.Promise;
import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.annotations.TestInfo;

/**
 * Interface for test execution context
 */
interface TestContext {
	/**
	 * Get the current test information
	 */
	function getTestInfo():TestInfo;

	/**
	 * Mark the test as failed with a message
	 */
	function fail(message:String):Void;

	/**
	 * Skip the current test with a reason
	 */
	function skip(reason:String):Void;

	/**
	 * Add a tag to the current test
	 */
	function addTag(tag:String):Void;

	/**
	 * Set a timeout for the current test
	 */
	function setTimeout(timeoutMs:Float):Void;
}

/**
 * Default implementation of TestContext
 */
class DefaultTestContext implements TestContext {
	final testInfo:TestInfo;
	final tags:Array<String>;
	var timeoutMs:Float;
	var failureMessage:String;
	var skipReason:String;
	var isSkipped:Bool = false;
	var isFailed:Bool = false;

	public function new(testInfo:TestInfo) {
		this.testInfo = testInfo;
		this.tags = testInfo.tags.copy();
		this.timeoutMs = testInfo.timeout;
	}

	public function getTestInfo():TestInfo {
		return testInfo;
	}

	public function fail(message:String):Void {
		isFailed = true;
		failureMessage = message;
	}

	public function skip(reason:String):Void {
		isSkipped = true;
		skipReason = reason;
	}

	public function addTag(tag:String):Void {
		if (tags.indexOf(tag) < 0) {
			tags.push(tag);
		}
	}

	public function setTimeout(timeoutMs:Float):Void {
		this.timeoutMs = timeoutMs;
	}

	public function getTimeout():Float {
		return timeoutMs;
	}

	public function getTags():Array<String> {
		return tags.copy();
	}

	public function getFailureMessage():String {
		return failureMessage;
	}

	public function getSkipReason():String {
		return skipReason;
	}

	public function isTestSkipped():Bool {
		return isSkipped;
	}

	public function isTestFailed():Bool {
		return isFailed;
	}
}
