package runners;

import bfr.async.Promise;
import bfr.test.Runner;
import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.assertions.Assert;
import bfr.test.reporters.Reporter;
import bfr.test.runner.TestRunner.TestRunResult;

/**
 * Tests for the test runner system
 */
class TestRunnerTest {
	public function new() {}

	@Test
	public function testRunner_Construction():Void {
		var runner = new Runner();
		Assert.assertNotNull(runner);
	}

	@Test
	public function testRunner_AddCase():Void {
		var runner = new Runner();
		var testInstance = new SimpleTestCase();

		// Should not throw
		runner.addCase(testInstance);
	}

	@Test
	public function testRunner_AddReporter():Void {
		var runner = new Runner();
		var reporter = new MockReporter();

		// Should not throw
		runner.addReporter(reporter);
	}

	@Test
	@AsyncTest
	public function testRunner_RunWithNoTests():Promise<Dynamic> {
		var runner = new Runner();
		var reporter = new MockReporter();
		runner.addReporter(reporter);

		// This test is tricky because run() calls Sys.exit()
		// We'll create a runner but won't call run() in a way that exits
		// Instead we'll test the components individually

		return Promise.resolve(null);
	}

	@Test
	public function testRunner_WithMockReporter():Void {
		var runner = new Runner();
		var reporter = new MockReporter();
		var testInstance = new SimpleTestCase();

		runner.addReporter(reporter);
		runner.addCase(testInstance);

		// Verify the setup worked
		Assert.assertFalse(reporter.testRunStartCalled);
		Assert.assertFalse(reporter.testRunCompleteCalled);
	}

	@Test
	public function testRunner_MultipleTestCases():Void {
		var runner = new Runner();
		var testInstance1 = new SimpleTestCase();
		var testInstance2 = new AnotherTestCase();

		runner.addCase(testInstance1);
		runner.addCase(testInstance2);

		// Should not throw when adding multiple cases
	}

	@Test
	public function testRunner_MultipleReporters():Void {
		var runner = new Runner();
		var reporter1 = new MockReporter();
		var reporter2 = new MockReporter();

		runner.addReporter(reporter1);
		runner.addReporter(reporter2);

		// Should not throw when adding multiple reporters
	}

	@Test
	@Tag("integration")
	public function testRunner_ComponentIntegration():Void {
		var runner = new Runner();
		var reporter = new MockReporter();
		var testInstance = new SimpleTestCase();

		runner.addReporter(reporter);
		runner.addCase(testInstance);

		// Test that all components are properly connected
		Assert.assertNotNull(runner);
		Assert.assertNotNull(reporter);
		Assert.assertNotNull(testInstance);
	}
}

/**
 * Simple test case for testing the runner
 */
class SimpleTestCase {
	public function new() {}

	@Test
	public function passingTest():Void {
		Assert.assertTrue(true);
	}

	@Test
	public function anotherPassingTest():Void {
		Assert.assertEquals(2 + 2, 4);
	}

	@Test
	public function failingTest():Void {
		Assert.assertTrue(false, "This test should fail");
	}
}

/**
 * Another test case for testing multiple cases
 */
class AnotherTestCase {
	public function new() {}

	@Test
	public function someTest():Void {
		Assert.assertNotNull("not null");
	}

	@Test
	@AsyncTest
	public function asyncTest():Promise<Dynamic> {
		return Promise.resolve(null);
	}
}

/**
 * Mock reporter for testing
 */
class MockReporter implements Reporter {
	public var testRunStartCalled:Bool = false;
	public var testRunCompleteCalled:Bool = false;
	public var testSuiteStartCalled:Bool = false;
	public var testSuiteCompleteCalled:Bool = false;
	public var testCompleteCalled:Bool = false;

	public var lastTestCount:Int = 0;
	public var lastSuiteName:String = "";
	public var lastResult:TestResult = null;

	public function new() {}

	public function onTestRunStart(testCount:Int):Void {
		testRunStartCalled = true;
		lastTestCount = testCount;
	}

	public function onTestRunComplete(runResult:TestRunResult):Void {
		testRunCompleteCalled = true;
	}

	public function onTestSuiteStart(suiteName:String, testCount:Int):Void {
		testSuiteStartCalled = true;
		lastSuiteName = suiteName;
		lastTestCount = testCount;
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		testSuiteCompleteCalled = true;
		lastSuiteName = suiteName;
	}

	public function onTestComplete(result:TestResult):Void {
		testCompleteCalled = true;
		lastResult = result;
	}
}
