package bfr.test.reporters;

import bfr.test.runner.TestRunner;

/**
 * Factory for creating and configuring test reporters based on compile-time defines
 * This moves reporter selection logic out of TestMain and into the framework
 */
class ReporterFactory {
	/**
	 * Create and add the appropriate reporter to the test runner based on compile-time configuration
	 * Uses -D flags from hxml files to determine format, verbosity, and colors
	 */
	public static function configureReporter(runner:TestRunner):Void {
		var format = getReporterFormat();
		var verbose = isVerboseMode();
		var colors = isColorsEnabled();

		switch (format) {
			case "json":
				runner.addReporter(new JsonStreamReporter());
			case "travis":
				runner.addReporter(new TravisReporter(colors, verbose));
			case "github":
				runner.addReporter(new GitHubReporter(colors, verbose));
			case "console" | _:
				runner.addReporter(new ConsoleReporter(colors, verbose));
		}
	}

	/**
	 * Get the reporter format from compile-time defines
	 * Priority: -D bfr_test_format=<format> > environment variable > default
	 */
	static function getReporterFormat():String {
		#if (bfr_test_format == "json")
		return "json";
		#elseif (bfr_test_format == "travis")
		return "travis";
		#elseif (bfr_test_format == "github")
		return "github";
		#elseif (bfr_test_format == "console")
		return "console";
		#else
		// Fallback to environment variable if no compile-time define
		var envFormat = getEnvironmentVariable("BFR_TEST_FORMAT");
		return envFormat != null ? envFormat.toLowerCase() : "console";
		#end
	}

	/**
	 * Check if verbose mode is enabled
	 * Priority: -D bfr_test_verbose > environment variable > default
	 */
	static function isVerboseMode():Bool {
		#if bfr_test_verbose
		return true;
		#else
		// Fallback to environment variable if no compile-time define
		var envVerbose = getEnvironmentVariable("BFR_TEST_VERBOSE");
		return envVerbose != null && envVerbose.toLowerCase() == "true";
		#end
	}

	/**
	 * Check if colors are enabled
	 * Priority: -D bfr_test_no_colors (disables) > environment variable > default (enabled)
	 */
	static function isColorsEnabled():Bool {
		#if bfr_test_no_colors
		return false;
		#else
		// Fallback to environment variable if no compile-time define
		var envColors = getEnvironmentVariable("BFR_TEST_COLORS");
		return envColors != null ? envColors.toLowerCase() != "false" : true;
		#end
	}

	/**
	 * Get environment variable in a cross-platform way
	 * This encapsulates the environment access logic
	 */
	static function getEnvironmentVariable(name:String):String {
		#if sys
		return Sys.getEnv(name);
		#elseif js
		var env = js.Syntax.code("typeof process !== 'undefined' && process.env ? process.env : {}");
		return Reflect.field(env, name);
		#else
		return null;
		#end
	}

	/**
	 * Get available reporter formats for help text
	 */
	public static function getAvailableFormats():Array<String> {
		return ["console", "json", "travis", "github"];
	}
}
