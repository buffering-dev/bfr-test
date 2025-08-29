package reporters;

import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.assertions.Assert;
import bfr.test.reporters.JsonStreamReporter;
import bfr.test.runner.TestRunner.TestRunResult;

/**
 * Tests for the JSON stream reporter
 */
class JsonStreamReporterTest {
	public function new() {}

	@Test
	public function testJsonReporter_Construction():Void {
		var reporter = new JsonStreamReporter();
		Assert.assertNotNull(reporter);
	}

	@Test
	public function testJsonReporter_WithCustomOutput():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));
		Assert.assertNotNull(reporter);
	}

	@Test
	public function testOnTestRunStart():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));

		reporter.onTestRunStart(3);

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("run_start", json.type);
		Assert.assertEquals(3, json.totalSuites);
		Assert.assertNotNull(json.timestamp);
	}

	@Test
	public function testOnTestSuiteStart():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));

		reporter.onTestSuiteStart("MyTestSuite", 5);

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("suite_start", json.type);
		Assert.assertEquals("MyTestSuite", json.suite);
		Assert.assertEquals(5, json.totalTests);
		Assert.assertNotNull(json.timestamp);
	}

	@Test
	public function testOnTestComplete():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));
		var result = createTestResult("testMethod", TestStatus.Passed, 10.5);

		reporter.onTestComplete(result);

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("test_result", json.type);
		Assert.assertNotNull(json.result);
		Assert.assertNotNull(json.timestamp);

		// Verify the result structure (assuming TestResult has toJson method)
		var resultJson = json.result;
		Assert.assertEquals("testMethod", resultJson.name);
	}

	@Test
	public function testOnTestSuiteComplete():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));

		reporter.onTestSuiteComplete("MyTestSuite");

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("suite_complete", json.type);
		Assert.assertEquals("MyTestSuite", json.suite);
		Assert.assertNotNull(json.timestamp);
	}

	@Test
	public function testOnTestRunComplete():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));
		var results = [
			createTestResult("test1", TestStatus.Passed, 10.0),
			createTestResult("test2", TestStatus.Failed, 15.0, "Failed test"),
			createTestResult("test3", TestStatus.Skipped, 0.0, "Skipped test")
		];
		var runResult = new TestRunResult(results, 100.0);

		reporter.onTestRunComplete(runResult);

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("run_complete", json.type);
		Assert.assertNotNull(json.summary);
		Assert.assertNotNull(json.timestamp);

		var summary = json.summary;
		Assert.assertEquals(3, summary.total);
		Assert.assertEquals(1, summary.passed);
		Assert.assertEquals(1, summary.failed);
		Assert.assertEquals(0, summary.errors);
		Assert.assertEquals(1, summary.skipped);
		Assert.assertEquals(100.0, summary.duration);
		Assert.assertFalse(summary.success);
	}

	@Test
	public function testCompleteWorkflow():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));

		// Simulate a complete test run
		reporter.onTestRunStart(1);
		reporter.onTestSuiteStart("TestSuite", 2);

		var result1 = createTestResult("test1", TestStatus.Passed, 10.0);
		reporter.onTestComplete(result1);

		var result2 = createTestResult("test2", TestStatus.Failed, 15.0, "Assertion failed");
		reporter.onTestComplete(result2);

		reporter.onTestSuiteComplete("TestSuite");

		var runResult = new TestRunResult([result1, result2], 50.0);
		reporter.onTestRunComplete(runResult);

		// Verify we have all the expected JSON messages
		Assert.assertEquals(6, output.length);

		var runStart = haxe.Json.parse(output[0]);
		Assert.assertEquals("run_start", runStart.type);

		var suiteStart = haxe.Json.parse(output[1]);
		Assert.assertEquals("suite_start", suiteStart.type);

		var testResult1 = haxe.Json.parse(output[2]);
		Assert.assertEquals("test_result", testResult1.type);

		var testResult2 = haxe.Json.parse(output[3]);
		Assert.assertEquals("test_result", testResult2.type);

		var suiteComplete = haxe.Json.parse(output[4]);
		Assert.assertEquals("suite_complete", suiteComplete.type);

		var runComplete = haxe.Json.parse(output[5]);
		Assert.assertEquals("run_complete", runComplete.type);
	}

	@Test
	public function testJsonValidation():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));

		// Test with special characters that might break JSON
		reporter.onTestSuiteStart("Test\"Suite\nWith\tSpecial\\Chars", 1);

		Assert.assertEquals(1, output.length);

		// Should parse without errors
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("suite_start", json.type);
		Assert.assertEquals("Test\"Suite\nWith\tSpecial\\Chars", json.suite);
	}

	@Test
	public function testErrorHandling():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));
		var result = createTestResult("testMethod", TestStatus.Error, 5.0, "Runtime\nerror\twith\ttabs");

		reporter.onTestComplete(result);

		Assert.assertEquals(1, output.length);

		// Should parse without errors despite special characters
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("test_result", json.type);
	}

	@Test
	@Tag("edge-case")
	public function testEmptyMessages():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));
		var result = createTestResult("testMethod", TestStatus.Passed, 10.0, "");

		reporter.onTestComplete(result);

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("test_result", json.type);
	}

	@Test
	@Tag("edge-case")
	public function testZeroDuration():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));
		var result = createTestResult("testMethod", TestStatus.Passed, 0.0);

		reporter.onTestComplete(result);

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("test_result", json.type);
	}

	@Test
	@Tag("edge-case")
	public function testLargeDuration():Void {
		var output:Array<String> = [];
		var reporter = new JsonStreamReporter((line) -> output.push(line));
		var result = createTestResult("testMethod", TestStatus.Timeout, 300000.0, "Long timeout");

		reporter.onTestComplete(result);

		Assert.assertEquals(1, output.length);
		var json = haxe.Json.parse(output[0]);
		Assert.assertEquals("test_result", json.type);
	}

	function createTestResult(name:String, status:TestStatus, duration:Float, ?message:String):TestResult {
		return new TestResult(name, status, duration, "test-platform", [], message != null ? message : "", null, null, 0.0, duration);
	}
}
