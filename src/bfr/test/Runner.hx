package bfr.test;

import bfr.async.Promise;
import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.annotations.TestInfo;
import bfr.test.execution.TestContext;
import bfr.test.reporters.Reporter;
import bfr.test.runner.TestExecutor;
import bfr.test.runner.TestRunner.TestRunResult as OldTestRunResult;

/**
	Test runner that manages test cases and execution.
	Simplified API inspired by other testing frameworks.
 */
class Runner {
	final testCases:Array<TestCase>;
	final reporters:Array<Reporter>;
	final executor:TestExecutor;
	final platformName:String;

	public function new() {
		this.testCases = [];
		this.reporters = [];
		this.platformName = Platform.getName();
		this.executor = new TestExecutor(platformName, false);
	}

	/**
		Add a test case instance to be executed.
		The test case should contain methods annotated with @Test.
	 */
	public function addCase(testInstance:Dynamic):Void {
		var className = Type.getClassName(Type.getClass(testInstance));
		var tests = bfr.test.macros.TestMacros.getTestMethods(testInstance);

		testCases.push(new TestCase(className, testInstance, tests));
	}

	/**
		Add a reporter to receive test events.
	 */
	public function addReporter(reporter:Reporter):Void {
		reporters.push(reporter);
	}

	/**
		Execute all registered test cases.
		Automatically handles exit codes and system exit for command-line usage.
	 */
	public function run():Promise<OldTestRunResult> {
		var promise = new Promise<OldTestRunResult>();
		var allResults:Array<TestResult> = [];
		var startTime = haxe.Timer.stamp() * 1000;

		// Notify reporters that testing is starting
		for (reporter in reporters) {
			reporter.onTestRunStart(testCases.length);
		}

		runTestCases(testCases, allResults).then((_) -> {
			var endTime = haxe.Timer.stamp() * 1000;
			var runResult = new OldTestRunResult(allResults, endTime - startTime);

			// Notify reporters that testing is complete
			for (reporter in reporters) {
				reporter.onTestRunComplete(runResult);
			}

			// Handle exit code automatically
			var exitCode = runResult.isSuccess() ? 0 : 1;
			#if (sys || nodejs)
			Sys.exit(exitCode);
			#end

			promise.fulfil(runResult);
			return null;
		}).recover((error) -> {
			trace('Test run failed: ${error}');
			#if (sys || nodejs)
			Sys.exit(1);
			#end
			promise.fail(error);
			return null;
		});

		return promise;
	}

	function runTestCases(cases:Array<TestCase>, results:Array<TestResult>):Promise<Bool> {
		if (cases.length == 0) {
			return Promise.resolve(true);
		}

		var testCase = cases[0];
		var remainingCases = cases.slice(1);

		return runSingleTestCase(testCase, results).flatMap((_) -> {
			return runTestCases(remainingCases, results);
		});
	}

	function runSingleTestCase(testCase:TestCase, results:Array<TestResult>):Promise<Bool> {
		// Notify reporters that a test suite is starting
		for (reporter in reporters) {
			reporter.onTestSuiteStart(testCase.name, testCase.tests.length);
		}

		return runTests(testCase, results).then((_) -> {
			// Notify reporters that the test suite is complete
			for (reporter in reporters) {
				reporter.onTestSuiteComplete(testCase.name);
			}
			return true;
		});
	}

	function runTests(testCase:TestCase, results:Array<TestResult>):Promise<Bool> {
		if (testCase.tests.length == 0) {
			return Promise.resolve(true);
		}

		var test = testCase.tests[0];
		var remainingTests = testCase.tests.slice(1);
		var context = new bfr.test.execution.TestContext.DefaultTestContext(test);

		var resultPromise = if (test.isAsync) {
			executor.executeAsync(testCase.instance, test, context);
		} else {
			Promise.resolve(executor.executeSync(testCase.instance, test, context));
		};

		return resultPromise.flatMap((result) -> {
			results.push(result);

			// Notify reporters of test completion
			for (reporter in reporters) {
				reporter.onTestComplete(result);
			}

			return runTests(new TestCase(testCase.name, testCase.instance, remainingTests), results);
		});
	}
}

/**
	Represents a test case (a class instance with test methods).
 */
class TestCase {
	public final name:String;
	public final instance:Dynamic;
	public final tests:Array<bfr.test.annotations.TestInfo>;

	public function new(name:String, instance:Dynamic, tests:Array<bfr.test.annotations.TestInfo>) {
		this.name = name;
		this.instance = instance;
		this.tests = tests;
	}
}
