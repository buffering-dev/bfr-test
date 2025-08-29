package bfr.test.config;

import bfr.test.errors.TestErrors;

/**
 * Centralized configuration system for bfr-test framework.
 * Provides type-safe configuration with validation and environment overrides.
 */
class TestConfig {
	// Test execution settings
	public final failFast:Bool;
	public final timeout:Float;
	public final verbose:Bool;
	public final parallel:Bool;
	public final seed:Int;

	// Test filtering
	public final patterns:Array<EReg>;
	public final tags:Array<String>;
	public final excludeTags:Array<String>;

	// Coverage and reporting
	public final coverage:Bool;
	public final coverageThreshold:Float;
	public final reportFormat:ReportFormat;
	public final outputDirectory:String;

	// Platform specific
	public final platformName:String;
	public final environmentVariables:Map<String, String>;

	public function new(?options:TestConfigOptions) {
		var opts = options != null ? options : {};

		// Apply defaults with environment overrides
		this.failFast = getEnvBool("BFR_TEST_FAIL_FAST", opts.failFast, false);
		this.timeout = getEnvFloat("BFR_TEST_TIMEOUT", opts.timeout, 5000.0);
		this.verbose = getEnvBool("BFR_TEST_VERBOSE", opts.verbose, false);
		this.parallel = getEnvBool("BFR_TEST_PARALLEL", opts.parallel, false);
		this.seed = getEnvInt("BFR_TEST_SEED", opts.seed, Std.random(999999));

		this.patterns = parsePatterns(getEnvString("BFR_TEST_PATTERNS", null), opts.patterns);
		this.tags = parseStringArray(getEnvString("BFR_TEST_TAGS", null), opts.tags);
		this.excludeTags = parseStringArray(getEnvString("BFR_TEST_EXCLUDE_TAGS", null), opts.excludeTags);

		this.coverage = getEnvBool("BFR_TEST_COVERAGE", opts.coverage, false);
		this.coverageThreshold = getEnvFloat("BFR_TEST_COVERAGE_THRESHOLD", opts.coverageThreshold, 80.0);
		this.reportFormat = parseReportFormat(getEnvString("BFR_TEST_REPORT_FORMAT", null), opts.reportFormat);
		this.outputDirectory = getEnvString("BFR_TEST_OUTPUT_DIR", opts.outputDirectory, "./test-results");

		this.platformName = getEnvString("BFR_TEST_PLATFORM", opts.platformName, detectPlatform());
		this.environmentVariables = collectEnvironmentVariables();

		validate();
	}

	/**
	 * Create a configuration with sensible defaults for different environments
	 */
	public static function forEnvironment(env:TestEnvironment):TestConfig {
		return switch (env) {
			case Development:
				new TestConfig({
					verbose: true,
					failFast: false,
					timeout: 10000.0,
					reportFormat: Console
				});

			case ContinuousIntegration:
				new TestConfig({
					verbose: true,
					failFast: true,
					timeout: 30000.0,
					coverage: true,
					coverageThreshold: 80.0,
					reportFormat: Json
				});

			case Production:
				new TestConfig({
					verbose: false,
					failFast: true,
					timeout: 5000.0,
					coverage: false,
					reportFormat: Minimal
				});
		};
	}

	/**
	 * Create a copy of this configuration with modified values
	 */
	public function with(?options:TestConfigOptions):TestConfig {
		var newOptions:TestConfigOptions = {
			failFast: options?.failFast ?? this.failFast,
			timeout: options?.timeout ?? this.timeout,
			verbose: options?.verbose ?? this.verbose,
			parallel: options?.parallel ?? this.parallel,
			seed: options?.seed ?? this.seed,
			patterns: options?.patterns ?? patternStrings(),
			tags: options?.tags ?? this.tags,
			excludeTags: options?.excludeTags ?? this.excludeTags,
			coverage: options?.coverage ?? this.coverage,
			coverageThreshold: options?.coverageThreshold ?? this.coverageThreshold,
			reportFormat: options?.reportFormat ?? this.reportFormat,
			outputDirectory: options?.outputDirectory ?? this.outputDirectory,
			platformName: options?.platformName ?? this.platformName
		};

		return new TestConfig(newOptions);
	}

	function validate():Void {
		if (timeout <= 0) {
			throw TestErrors.configuration("Timeout must be positive", "timeout", timeout);
		}

		if (coverageThreshold < 0 || coverageThreshold > 100) {
			throw TestErrors.configuration("Coverage threshold must be between 0 and 100", "coverageThreshold", coverageThreshold, [0, 100]);
		}

		if (seed < 0) {
			throw TestErrors.configuration("Seed must be non-negative", "seed", seed);
		}
	}

	function patternStrings():Array<String> {
		return patterns.map(p -> p.toString());
	}

	// Environment variable helpers
	static function getEnvBool(key:String, override:Null<Bool>, defaultValue:Bool):Bool {
		if (override != null)
			return override;

		var envValue = getSystemEnv(key);
		if (envValue == null)
			return defaultValue;

		return envValue.toLowerCase() == "true" || envValue == "1";
	}

	static function getEnvFloat(key:String, override:Null<Float>, defaultValue:Float):Float {
		if (override != null)
			return override;

		var envValue = getSystemEnv(key);
		if (envValue == null)
			return defaultValue;

		var parsed = Std.parseFloat(envValue);
		return Math.isNaN(parsed) ? defaultValue : parsed;
	}

	static function getEnvInt(key:String, override:Null<Int>, defaultValue:Int):Int {
		if (override != null)
			return override;

		var envValue = getSystemEnv(key);
		if (envValue == null)
			return defaultValue;

		var parsed = Std.parseInt(envValue);
		return parsed != null ? parsed : defaultValue;
	}

	static function getEnvString(key:String, override:Null<String>, ?defaultValue:String):String {
		if (override != null)
			return override;

		var envValue = getSystemEnv(key);
		return envValue != null ? envValue : defaultValue;
	}

	static function getSystemEnv(key:String):Null<String> {
		#if sys
		return Sys.getEnv(key);
		#elseif js
		try {
			return untyped process.env[key];
		} catch (e:Dynamic) {
			return null;
		}
		#else
		return null;
		#end
	}

	static function parsePatterns(envValue:Null<String>, override:Null<Array<String>>):Array<EReg> {
		var patterns = override != null ?override:envValue != null ? envValue.split(",") : [];

		return patterns.map(p -> new EReg(p.trim(), "i"));
	}

	static function parseStringArray(envValue:Null<String>, override:Null<Array<String>>):Array<String> {
		return override != null ?override:envValue != null ? envValue.split(",").map(s -> s.trim()) : [];
	}

	static function parseReportFormat(envValue:Null<String>, override:Null<ReportFormat>):ReportFormat {
		if (override != null)
			return override;
		if (envValue == null)
			return Console;

		return switch (envValue.toLowerCase()) {
			case "console": Console;
			case "json": Json;
			case "minimal": Minimal;
			case "junit": JUnit;
			default: Console;
		};
	}

	static function detectPlatform():String {
		#if js
		return "javascript";
		#elseif cpp
		return "cpp";
		#elseif java
		return "java";
		#elseif python
		return "python";
		#elseif php
		return "php";
		#elseif hl
		return "hashlink";
		#elseif interp
		return "interpreter";
		#elseif neko
		return "neko";
		#else
		return "unknown";
		#end
	}

	static function collectEnvironmentVariables():Map<String, String> {
		var env = new Map<String, String>();

		#if sys
		var systemEnv = Sys.environment();
		for (key in systemEnv.keys()) {
			if (key.indexOf("BFR_TEST") == 0) {
				env.set(key, systemEnv.get(key));
			}
		}
		#end

		return env;
	}
}

/**
 * Configuration options for creating TestConfig instances
 */
typedef TestConfigOptions = {
	?failFast:Bool,
	?timeout:Float,
	?verbose:Bool,
	?parallel:Bool,
	?seed:Int,
	?patterns:Array<String>,
	?tags:Array<String>,
	?excludeTags:Array<String>,
	?coverage:Bool,
	?coverageThreshold:Float,
	?reportFormat:ReportFormat,
	?outputDirectory:String,
	?platformName:String
};

/**
 * Supported report formats
 */
enum ReportFormat {
	Console;
	Json;
	Minimal;
	JUnit;
}

/**
 * Test execution environments
 */
enum TestEnvironment {
	Development;
	ContinuousIntegration;
	Production;
}
