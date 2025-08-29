package bfr.test;

// Re-export main API classes for easier imports
typedef Assert = bfr.test.assertions.Assert;
typedef Matchers = bfr.test.matchers.Matchers;
typedef Runner = bfr.test.Runner;
typedef Report = bfr.test.Report;
typedef TestResult = bfr.test.TestResult;
typedef TestStatus = bfr.test.TestStatus;
typedef TestRunResult = bfr.test.runner.TestRunner.TestRunResult;
typedef Platform = bfr.test.Platform;

// Legacy exports for backward compatibility
typedef TestRunner = bfr.test.runner.TestRunner;
typedef TestRunConfig = bfr.test.runner.TestRunner.TestRunConfig;
typedef ConsoleReporter = bfr.test.reporters.ConsoleReporter;
typedef JsonStreamReporter = bfr.test.reporters.JsonStreamReporter;
typedef TravisReporter = bfr.test.reporters.TravisReporter;
typedef GitHubReporter = bfr.test.reporters.GitHubReporter;

/**
 * Main entry point for the bfr.test framework
 */
class BfrTest {
	/**
	 * Create a test runner with the specified configuration
	 */
	public static function createRunner(?config:TestRunConfig, ?platform:String):TestRunner {
		if (config == null) {
			config = new TestRunConfig();
		}

		if (platform == null) {
			platform = Platform.getName();
		}

		return new TestRunner(config, platform);
	}

	/**
	 * Run tests discovered by macro (simplified version for now)
	 */
	public static macro function run(?configExpr:haxe.macro.Expr, ?packagePath:String):haxe.macro.Expr {
		if (packagePath == null) {
			packagePath = "tests";
		}

		return macro {
			var config = $configExpr != null ? $configExpr : new bfr.test.runner.TestRunner.TestRunConfig();
			var platform = bfr.test.Platform.getName();
			var runner = new bfr.test.runner.TestRunner(config, platform);
			runner; // Return the runner for manual test registration
		};
	}

	/**
	 * Get the current platform name
	 */
	public static function getPlatformName():String {
		return Platform.getName();
	}
}
