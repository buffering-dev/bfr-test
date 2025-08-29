package;

import bfr.test.Report;
import bfr.test.Runner;
import configuration.ConfigurationTest;
import core.AnnotationSystemTest;
import core.AssertionSystemTest;
import core.MatcherSystemTest;
import core.TestExecutionTest;
import platform.PlatformDetectionTest;
import reporters.ConsoleReporterTest;
import reporters.JsonStreamReporterTest;
import runners.TestRunnerTest;

// Import all test classes

/**
 * Main entry point for bfr-test self-tests
 */
class SelfTestMain {
	public static function main():Void {
		var runner = new Runner();

		// Configure reporter based on environment
		Report.create(runner);

		// Register all test cases
		runner.addCase(new AssertionSystemTest());
		runner.addCase(new MatcherSystemTest());
		runner.addCase(new AnnotationSystemTest());
		runner.addCase(new TestExecutionTest());
		runner.addCase(new TestRunnerTest());
		runner.addCase(new ConsoleReporterTest());
		runner.addCase(new JsonStreamReporterTest());
		runner.addCase(new PlatformDetectionTest());
		runner.addCase(new ConfigurationTest());

		// Run all tests
		runner.run();
	}
}
