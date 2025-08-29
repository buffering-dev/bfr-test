package bfr.test;

import bfr.test.Runner;
import bfr.test.reporters.ConsoleReporter;
import bfr.test.reporters.GitHubReporter;
import bfr.test.reporters.JsonStreamReporter;
import bfr.test.reporters.TravisReporter;

/**
	Factory for creating and configuring test reporters.
	Provides a simple API for setting up test output formatting.
 */
class Report {
	/**
		Create and configure a reporter for the runner based on format.
		This is the main entry point for setting up test reporting.
	 */
	public static function create(runner:Runner, ?format:String):Void {
		if (format == null) {
			format = getDefaultFormat();
		}

		var verbose = isVerboseMode();
		var colors = isColorsEnabled();

		switch (format.toLowerCase()) {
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
		Create a console reporter with custom settings.
	 */
	public static function console(runner:Runner, ?colors:Bool, ?verbose:Bool):Void {
		if (colors == null)
			colors = isColorsEnabled();
		if (verbose == null)
			verbose = isVerboseMode();
		runner.addReporter(new ConsoleReporter(colors, verbose));
	}

	/**
		Create a JSON stream reporter.
	 */
	public static function json(runner:Runner):Void {
		runner.addReporter(new JsonStreamReporter());
	}

	/**
		Create a Travis CI reporter.
	 */
	public static function travis(runner:Runner, ?colors:Bool, ?verbose:Bool):Void {
		if (colors == null)
			colors = isColorsEnabled();
		if (verbose == null)
			verbose = isVerboseMode();
		runner.addReporter(new TravisReporter(colors, verbose));
	}

	/**
		Create a GitHub Actions reporter.
	 */
	public static function github(runner:Runner, ?colors:Bool, ?verbose:Bool):Void {
		if (colors == null)
			colors = isColorsEnabled();
		if (verbose == null)
			verbose = isVerboseMode();
		runner.addReporter(new GitHubReporter(colors, verbose));
	}

	/**
		Get the default format from environment or compile-time defines.
	 */
	static function getDefaultFormat():String {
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
		Check if verbose mode is enabled.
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
		Check if colors are enabled.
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
		Get environment variable in a cross-platform way.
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
		Get available reporter formats.
	 */
	public static function getAvailableFormats():Array<String> {
		return ["console", "json", "travis", "github"];
	}
}
