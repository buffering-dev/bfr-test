package bfr.test.reporters;

import bfr.test.TestResult;
import bfr.test.runner.TestRunner.TestRunResult;

/**
 * Interface for test result reporters
 */
interface Reporter {
	/**
	 * Called when a test run starts
	 */
	function onTestRunStart(totalSuites:Int):Void;

	/**
	 * Called when a test suite starts
	 */
	function onTestSuiteStart(suiteName:String, totalTests:Int):Void;

	/**
	 * Called when a single test completes
	 */
	function onTestComplete(result:TestResult):Void;

	/**
	 * Called when a test suite completes
	 */
	function onTestSuiteComplete(suiteName:String):Void;

	/**
	 * Called when the entire test run completes
	 */
	function onTestRunComplete(result:TestRunResult):Void;
}
