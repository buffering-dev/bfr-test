package core;

import bfr.async.Promise;
import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.annotations.TestInfo;
import bfr.test.assertions.Assert;
import bfr.test.assertions.AssertionError;
import bfr.test.execution.TestContext.DefaultTestContext;
import bfr.test.runner.TestExecutor;

/**
 * Tests for the test execution system
 */
class TestExecutionTest {
	public function new() {}

	@Test
	public function testExecuteSync_SuccessfulTest():Void {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("passingTest");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		var result = executor.executeSync(testInstance, testInfo, context);

		Assert.assertEquals(TestStatus.Passed, result.status);
		Assert.assertEquals("passingTest", result.name);
		Assert.assertEquals("test-platform", result.platform);
		Assert.assertEquals("", result.message); // Empty string, not null
		Assert.assertTrue(result.durationMs >= 0);
	}

	@Test
	public function testExecuteSync_FailingTest():Void {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("failingTest");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		var result = executor.executeSync(testInstance, testInfo, context);

		Assert.assertEquals(TestStatus.Failed, result.status);
		Assert.assertEquals("failingTest", result.name);
		Assert.assertNotNull(result.message);
		Assert.assertTrue(result.message.indexOf("Test assertion failed") >= 0);
	}

	@Test
	public function testExecuteSync_ErrorTest():Void {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("errorTest");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		var result = executor.executeSync(testInstance, testInfo, context);

		Assert.assertEquals(TestStatus.Error, result.status);
		Assert.assertEquals("errorTest", result.name);
		Assert.assertNotNull(result.message);
	}

	@Test
	public function testExecuteSync_SkippedTest():Void {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("anyTest", false, 5000, null, null, null, false, true, "Test skipped");
		var context = new DefaultTestContext(testInfo);
		// Simulate skip behavior - the test should check for skip in testInfo
		context.skip("Test skipped");
		var testInstance = new MockTestClass();

		var result = executor.executeSync(testInstance, testInfo, context);

		Assert.assertEquals(TestStatus.Skipped, result.status);
		Assert.assertEquals("anyTest", result.name);
		Assert.assertEquals("Test skipped", result.message);
	}

	@Test
	public function testExecuteSync_MissingMethod():Void {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("nonExistentMethod");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		var result = executor.executeSync(testInstance, testInfo, context);

		Assert.assertEquals(TestStatus.Error, result.status);
		Assert.assertTrue(result.message.indexOf("not found") >= 0);
	}

	@Test
	@AsyncTest
	public function testExecuteAsync_SuccessfulTest():Promise<Dynamic> {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("asyncPassingTest", true);
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		return executor.executeAsync(testInstance, testInfo, context).then((result) -> {
			Assert.assertEquals(TestStatus.Passed, result.status);
			Assert.assertEquals("asyncPassingTest", result.name);
			Assert.assertNull(result.message);
			return null;
		});
	}

	@Test
	@AsyncTest
	public function testExecuteAsync_FailingTest():Promise<Dynamic> {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("asyncFailingTest", true);
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		return executor.executeAsync(testInstance, testInfo, context).then((result) -> {
			Assert.assertEquals(TestStatus.Failed, result.status);
			Assert.assertEquals("asyncFailingTest", result.name);
			Assert.assertNotNull(result.message);
			return null;
		});
	}

	@Test
	@AsyncTest
	public function testExecuteAsync_SkippedTest():Promise<Dynamic> {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("anyAsyncTest", true, 5000, null, null, null, false, true, "Async test skipped");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		return executor.executeAsync(testInstance, testInfo, context).then((result) -> {
			Assert.assertEquals(TestStatus.Skipped, result.status);
			Assert.assertEquals("anyAsyncTest", result.name);
			Assert.assertEquals("Async test skipped", result.message);
			return null;
		});
	}

	@Test
	public function testCreateResult_WithAllParameters():Void {
		var executor = new TestExecutor("test-platform", true); // Enable coverage
		var testInfo = new TestInfo("testMethod", false, 5000, ["unit", "fast"]);
		var context = new DefaultTestContext(testInfo);

		var result = createTestResult(testInfo, TestStatus.Passed, 123.45);

		Assert.assertEquals("testMethod", result.name);
		Assert.assertEquals(TestStatus.Passed, result.status);
		Assert.assertTrue(result.durationMs >= 0); // Duration should be positive
		Assert.assertEquals("test-platform", result.platform);
		Assert.assertEquals(2, result.tags.length);
	}

	@Test
	public function testExecutor_WithCoverageEnabled():Void {
		var executor = new TestExecutor("test-platform", true);
		Assert.assertEquals("test-platform", executor.platformName);

		// Test that executor can be created with coverage enabled
		var testInfo = new TestInfo("simpleTest");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		var result = executor.executeSync(testInstance, testInfo, context);
		Assert.assertEquals(TestStatus.Passed, result.status);
	}

	@Test
	@Tag("edge-case")
	public function testExecuteSync_WithLongRunningTest():Void {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("longRunningTest");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		var startTime = haxe.Timer.stamp() * 1000;
		var result = executor.executeSync(testInstance, testInfo, context);
		var endTime = haxe.Timer.stamp() * 1000;

		Assert.assertEquals(TestStatus.Passed, result.status);
		Assert.assertTrue(result.durationMs >= 0);
		Assert.assertTrue(endTime - startTime >= result.durationMs);
	}

	@Test
	@Tag("edge-case")
	public function testExecuteSync_WithTestThatModifiesContext():Void {
		var executor = new TestExecutor("test-platform");
		var testInfo = new TestInfo("contextModifyingTest");
		var context = new DefaultTestContext(testInfo);
		var testInstance = new MockTestClass();

		var result = executor.executeSync(testInstance, testInfo, context);

		// The test method sets a failure in the context
		Assert.assertEquals(TestStatus.Failed, result.status);
		Assert.assertNotNull(result.message);
	}

	function createTestResult(testInfo:TestInfo, status:TestStatus, duration:Float, ?message:String, ?stackTrace:String):TestResult {
		return new TestResult(testInfo.getFullName(), status, duration, "test-platform", testInfo.tags, message, stackTrace, null, 0.0, duration);
	}
}

/**
 * Mock test class for testing the executor
 */
class MockTestClass {
	public function new() {}

	public function passingTest():Void {
		// This test passes
	}

	public function failingTest():Void {
		throw new AssertionError("Test assertion failed");
	}

	public function errorTest():Void {
		throw new haxe.Exception("Unexpected error");
	}

	public function asyncPassingTest():Promise<Dynamic> {
		return Promise.resolve(null);
	}

	public function asyncFailingTest():Promise<Dynamic> {
		return Promise.reject(new AssertionError("Async test failed"));
	}

	public function longRunningTest():Void {
		// Simulate some work
		var start = haxe.Timer.stamp();
		while (haxe.Timer.stamp() - start < 0.001) {
			// Busy wait for 1ms
		}
	}

	public function contextModifyingTest():Void {
		// This test would typically interact with the test context
		// For this mock, we'll simulate by throwing an assertion error
		throw new AssertionError("Context was modified to indicate failure");
	}

	public function simpleTest():Void {
		// A simple passing test
	}
}
