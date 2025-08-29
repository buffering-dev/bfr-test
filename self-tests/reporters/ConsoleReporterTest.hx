package reporters;

import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.assertions.Assert;
import bfr.test.reporters.ConsoleReporter;
import bfr.test.reporters.Reporter;
import bfr.test.runner.TestRunner.TestRunResult;

/**
 * Tests for the console reporter
 */
class ConsoleReporterTest {
	public function new() {}

	@Test
	public function testConsoleReporter_Construction():Void {
		var reporter = new ConsoleReporter();
		Assert.assertNotNull(reporter);
	}

	@Test
	public function testConsoleReporter_WithColors():Void {
		var reporter = new ConsoleReporter(true, false);
		Assert.assertNotNull(reporter);
	}

	@Test
	public function testConsoleReporter_WithoutColors():Void {
		var reporter = new ConsoleReporter(false, false);
		Assert.assertNotNull(reporter);
	}

	@Test
	public function testConsoleReporter_VerboseMode():Void {
		var reporter = new ConsoleReporter(true, true);
		Assert.assertNotNull(reporter);
	}

	@Test
	public function testOnTestRunStart():Void {
		var reporter = new TestableConsoleReporter();

		reporter.onTestRunStart(3);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("Starting test run") >= 0);
		Assert.assertTrue(reporter.output.indexOf("3 suite") >= 0);
	}

	@Test
	public function testOnTestSuiteStart():Void {
		var reporter = new TestableConsoleReporter();

		reporter.onTestSuiteStart("MyTestSuite", 5);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("MyTestSuite") >= 0);
	}

	@Test
	public function testOnTestComplete_PassedTest():Void {
		var reporter = new TestableConsoleReporter();
		var result = createTestResult("testMethod", TestStatus.Passed, 10.5);

		reporter.onTestComplete(result);

		Assert.assertTrue(reporter.output.length > 0);
		// In non-verbose mode, passed tests show as dots
		Assert.assertTrue(reporter.output.indexOf(".") >= 0 || reporter.output.indexOf("✓") >= 0);
	}

	@Test
	public function testOnTestComplete_FailedTest():Void {
		var reporter = new TestableConsoleReporter();
		var result = createTestResult("testMethod", TestStatus.Failed, 15.0, "Assertion failed");

		reporter.onTestComplete(result);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("✗") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Assertion failed") >= 0);
	}

	@Test
	public function testOnTestComplete_ErrorTest():Void {
		var reporter = new TestableConsoleReporter();
		var result = createTestResult("testMethod", TestStatus.Error, 5.0, "Runtime error");

		reporter.onTestComplete(result);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("⚠") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Runtime error") >= 0);
	}

	@Test
	public function testOnTestComplete_SkippedTest():Void {
		var reporter = new TestableConsoleReporter();
		var result = createTestResult("testMethod", TestStatus.Skipped, 0.0, "Test skipped");

		reporter.onTestComplete(result);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("◦") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Test skipped") >= 0);
	}

	@Test
	public function testOnTestComplete_TimeoutTest():Void {
		var reporter = new TestableConsoleReporter();
		var result = createTestResult("testMethod", TestStatus.Timeout, 5000.0, "Test timed out");

		reporter.onTestComplete(result);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("⏱") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Test timed out") >= 0);
	}

	@Test
	public function testOnTestSuiteComplete():Void {
		var reporter = new TestableConsoleReporter();

		reporter.onTestSuiteComplete("MyTestSuite");

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("MyTestSuite") >= 0);
		Assert.assertTrue(reporter.output.indexOf("complete") >= 0);
	}

	@Test
	public function testOnTestRunComplete_AllPassed():Void {
		var reporter = new TestableConsoleReporter();
		var results = [
			createTestResult("test1", TestStatus.Passed, 10.0),
			createTestResult("test2", TestStatus.Passed, 15.0),
			createTestResult("test3", TestStatus.Passed, 8.0)
		];
		var runResult = new TestRunResult(results, 100.0);

		reporter.onTestRunComplete(runResult);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("Test Results") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Total: 3") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Passed: 3") >= 0);
		Assert.assertTrue(reporter.output.indexOf("All tests passed") >= 0);
	}

	@Test
	public function testOnTestRunComplete_WithFailures():Void {
		var reporter = new TestableConsoleReporter();
		var results = [
			createTestResult("test1", TestStatus.Passed, 10.0),
			createTestResult("test2", TestStatus.Failed, 15.0, "Failed test"),
			createTestResult("test3", TestStatus.Error, 8.0, "Error test")
		];
		var runResult = new TestRunResult(results, 150.0);

		reporter.onTestRunComplete(runResult);

		Assert.assertTrue(reporter.output.length > 0);
		Assert.assertTrue(reporter.output.indexOf("Total: 3") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Passed: 1") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Failed: 1") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Errors: 1") >= 0);
		Assert.assertTrue(reporter.output.indexOf("Some tests failed") >= 0);
	}

	@Test
	public function testOnTestRunComplete_WithSkipped():Void {
		var reporter = new TestableConsoleReporter();
		var results = [
			createTestResult("test1", TestStatus.Passed, 10.0),
			createTestResult("test2", TestStatus.Skipped, 0.0, "Skipped test")
		];
		var runResult = new TestRunResult(results, 50.0);

		reporter.onTestRunComplete(runResult);

		Assert.assertTrue(reporter.output.indexOf("Skipped: 1") >= 0);
	}

	@Test
	public function testVerboseMode_ShowsAllTests():Void {
		var reporter = new TestableConsoleReporter(true, true); // verbose mode
		var result = createTestResult("testMethod", TestStatus.Passed, 10.5);

		reporter.onTestComplete(result);

		Assert.assertTrue(reporter.output.indexOf("testMethod") >= 0);
		Assert.assertTrue(reporter.output.indexOf("✓") >= 0);
	}

	@Test
	public function testDurationFormatting():Void {
		var reporter = new TestableConsoleReporter(true, true); // Use verbose mode to see durations

		// Test sub-millisecond duration
		var result1 = createTestResult("test1", TestStatus.Passed, 0.5);
		reporter.clearOutput();
		reporter.onTestComplete(result1);
		Assert.assertTrue(reporter.output.indexOf("(<1ms)") >= 0);

		// Test millisecond duration
		var result2 = createTestResult("test2", TestStatus.Passed, 123.0);
		reporter.clearOutput();
		reporter.onTestComplete(result2);
		Assert.assertTrue(reporter.output.indexOf("(123ms)") >= 0);

		// Test second duration
		var result3 = createTestResult("test3", TestStatus.Passed, 2500.0);
		reporter.clearOutput();
		reporter.onTestComplete(result3);
		Assert.assertTrue(reporter.output.indexOf("(2.5s)") >= 0);
	}

	@Test
	public function testColorHandling():Void {
		// Test with colors enabled
		var colorReporter = new TestableConsoleReporter(true, false);
		var result = createTestResult("test", TestStatus.Failed, 10.0, "Failed");
		colorReporter.onTestComplete(result);
		// We can't easily test ANSI codes in this test, but ensure no errors occur
		Assert.assertTrue(colorReporter.output.length > 0);

		// Test with colors disabled
		var noColorReporter = new TestableConsoleReporter(false, false);
		noColorReporter.onTestComplete(result);
		Assert.assertTrue(noColorReporter.output.length > 0);
	}

	@Test
	@Tag("edge-case")
	public function testProgressDots():Void {
		var reporter = new TestableConsoleReporter(true, false); // non-verbose

		// Add many passing tests to test dot wrapping
		for (i in 0...55) {
			var result = createTestResult('test${i}', TestStatus.Passed, 1.0);
			reporter.onTestComplete(result);
		}

		// Should contain dots and newlines for wrapping
		Assert.assertTrue(reporter.output.indexOf(".") >= 0);
	}

	function createTestResult(name:String, status:TestStatus, duration:Float, ?message:String):TestResult {
		return new TestResult(name, status, duration, "test-platform", [], message != null ? message : "", null, null, 0.0, duration);
	}
}

/**
 * Testable version of ConsoleReporter that captures output instead of printing
 */
class TestableConsoleReporter extends ConsoleReporter {
	public var output:String = "";

	public function new(useColors:Bool = false, verbose:Bool = false) {
		super(useColors, verbose);
	}

	public function clearOutput():Void {
		output = "";
	}

	override function println(text:String):Void {
		output += text + "\n";
	}

	override function print(text:String):Void {
		output += text;
	}
}
