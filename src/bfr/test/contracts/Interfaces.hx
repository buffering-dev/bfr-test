package bfr.test.contracts;

import bfr.async.Promise;
import bfr.test.TestResult;
import bfr.test.annotations.TestInfo;

/**
 * Core interface for test execution contexts.
 * Provides environment and utilities for individual test execution.
 */
interface ITestContext {
	/**
	 * Get the current test information
	 */
	function getTestInfo():TestInfo;

	/**
	 * Get the platform name for this test execution
	 */
	function getPlatformName():String;

	/**
	 * Add a cleanup function to be called after test completion
	 */
	function addCleanup(cleanup:Void->Void):Void;

	/**
	 * Mark this test as skipped with an optional reason
	 */
	function skip(?reason:String):Void;

	/**
	 * Get test-specific configuration or data
	 */
	function getData(key:String):Dynamic;

	/**
	 * Set test-specific configuration or data
	 */
	function setData(key:String, value:Dynamic):Void;
}

/**
 * Interface for test execution engines.
 * Handles the actual running of test methods.
 */
interface ITestExecutor {
	/**
	 * Execute a synchronous test method
	 */
	function executeSync(instance:Dynamic, testInfo:TestInfo, context:ITestContext):TestResult;

	/**
	 * Execute an asynchronous test method
	 */
	function executeAsync(instance:Dynamic, testInfo:TestInfo, context:ITestContext):Promise<TestResult>;

	/**
	 * Get the platform name this executor is running on
	 */
	function getPlatformName():String;

	/**
	 * Check if coverage collection is enabled
	 */
	function isCoverageEnabled():Bool;
}

/**
 * Interface for test discovery mechanisms.
 * Responsible for finding and organizing test methods.
 */
interface ITestDiscovery {
	/**
	 * Discover all test methods in a given class instance
	 */
	function discoverTests(instance:Dynamic):Array<TestInfo>;

	/**
	 * Check if a method qualifies as a test
	 */
	function isTestMethod(instance:Dynamic, methodName:String):Bool;

	/**
	 * Get setup methods for a test class
	 */
	function getSetupMethods(instance:Dynamic):Array<String>;

	/**
	 * Get teardown methods for a test class
	 */
	function getTeardownMethods(instance:Dynamic):Array<String>;
}

/**
 * Interface for test result reporting.
 * Handles formatting and output of test results.
 */
interface IReporter {
	/**
	 * Called when the test run begins
	 */
	function onTestRunStart(totalSuites:Int):Void;

	/**
	 * Called when a test suite begins execution
	 */
	function onTestSuiteStart(suiteName:String, testCount:Int):Void;

	/**
	 * Called when an individual test completes
	 */
	function onTestComplete(result:TestResult):Void;

	/**
	 * Called when a test suite completes
	 */
	function onTestSuiteComplete(suiteName:String):Void;

	/**
	 * Called when the entire test run completes
	 */
	function onTestRunComplete(runResult:Dynamic):Void;

	/**
	 * Get the name of this reporter
	 */
	function getName():String;
}

/**
 * Interface for test filtering strategies.
 * Determines which tests should be executed.
 */
interface ITestFilter {
	/**
	 * Check if a test should be included in the test run
	 */
	function shouldInclude(testInfo:TestInfo):Bool;

	/**
	 * Get a description of what this filter does
	 */
	function getDescription():String;
}

/**
 * Interface for test lifecycle hooks.
 * Allows extensions to hook into test execution phases.
 */
interface ITestHook {
	/**
	 * Called before each test method execution
	 */
	function beforeTest(instance:Dynamic, testInfo:TestInfo, context:ITestContext):Void;

	/**
	 * Called after each test method execution
	 */
	function afterTest(instance:Dynamic, testInfo:TestInfo, context:ITestContext, result:TestResult):Void;

	/**
	 * Called before each test suite execution
	 */
	function beforeSuite(suiteName:String, instance:Dynamic):Void;

	/**
	 * Called after each test suite execution
	 */
	function afterSuite(suiteName:String, instance:Dynamic):Void;

	/**
	 * Get the priority of this hook (higher numbers run first)
	 */
	function getPriority():Int;
}

/**
 * Interface for assertion implementations.
 * Provides standard assertion methods with clear error reporting.
 */
interface IAssertions {
	/**
	 * Assert that a condition is true
	 */
	function isTrue(condition:Bool, ?message:String):Void;

	/**
	 * Assert that a condition is false
	 */
	function isFalse(condition:Bool, ?message:String):Void;

	/**
	 * Assert that two values are equal
	 */
	function equals<T>(expected:T, actual:T, ?message:String):Void;

	/**
	 * Assert that two values are not equal
	 */
	function notEquals<T>(expected:T, actual:T, ?message:String):Void;

	/**
	 * Assert that a value is null
	 */
	function isNull(value:Dynamic, ?message:String):Void;

	/**
	 * Assert that a value is not null
	 */
	function isNotNull(value:Dynamic, ?message:String):Void;

	/**
	 * Immediately fail the test with a message
	 */
	function fail(?message:String):Void;
}
