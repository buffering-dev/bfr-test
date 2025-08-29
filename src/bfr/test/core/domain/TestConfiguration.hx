package bfr.test.core.domain;

import bfr.test.core.errors.DomainError;

/**
 * Centralized, immutable configuration for the test framework.
 * Provides type-safe configuration with validation and environment overrides.
 */
class TestConfiguration {
	// Execution settings
	public final failFast:Bool;
	public final timeoutMs:Float;
	public final verbose:Bool;
	public final parallel:Bool;
	public final maxConcurrency:Int;
	public final seed:Int;

	// Test filtering
	public final includePatterns:Array<String>;
	public final excludePatterns:Array<String>;
	public final includeTags:Array<String>;
	public final excludeTags:Array<String>;

	// Coverage and performance
	public final coverage:CoverageConfiguration;
	public final performance:PerformanceConfiguration;

	// Reporting
	public final reporting:ReportingConfiguration;

	// Platform and environment
	public final platform:PlatformConfiguration;

	private function new(builder:ConfigurationBuilder) {
		this.failFast = builder.failFast;
		this.timeoutMs = builder.timeoutMs;
		this.verbose = builder.verbose;
		this.parallel = builder.parallel;
		this.maxConcurrency = builder.maxConcurrency;
		this.seed = builder.seed;

		this.includePatterns = builder.includePatterns.copy();
		this.excludePatterns = builder.excludePatterns.copy();
		this.includeTags = builder.includeTags.copy();
		this.excludeTags = builder.excludeTags.copy();

		this.coverage = builder.coverage;
		this.performance = builder.performance;
		this.reporting = builder.reporting;
		this.platform = builder.platform;

		validate();
	}

	/**
	 * Create a configuration with sensible defaults
	 */
	public static function defaults():TestConfiguration {
		return builder().withTimeout(5000)
			.withSeed(Std.random(999999))
			.withMaxConcurrency(detectOptimalConcurrency())
			.build();
	}

	/**
	 * Create a configuration optimized for development
	 */
	public static function forDevelopment():TestConfiguration {
		return builder().withVerbose(true)
			.withTimeout(10000)
			.withFailFast(false)
			.withCoverage(CoverageConfiguration.disabled())
			.withReporting(ReportingConfiguration.console())
			.build();
	}

	/**
	 * Create a configuration optimized for CI/CD
	 */
	public static function forContinuousIntegration():TestConfiguration {
		return builder().withVerbose(true)
			.withFailFast(true)
			.withTimeout(30000)
			.withParallel(true)
			.withCoverage(CoverageConfiguration.withThreshold(80))
			.withReporting(ReportingConfiguration.json())
			.withPerformance(PerformanceConfiguration.withBudgets())
			.build();
	}

	/**
	 * Create a configuration from environment variables
	 */
	public static function fromEnvironment():TestConfiguration {
		var envReader = new EnvironmentReader();

		return builder().withFailFast(envReader.getBool("BFR_TEST_FAIL_FAST", false))
			.withTimeout(envReader.getFloat("BFR_TEST_TIMEOUT", 5000))
			.withVerbose(envReader.getBool("BFR_TEST_VERBOSE", false))
			.withParallel(envReader.getBool("BFR_TEST_PARALLEL", false))
			.withSeed(envReader.getInt("BFR_TEST_SEED", Std.random(999999)))
			.withIncludePatterns(envReader.getStringArray("BFR_TEST_INCLUDE"))
			.withExcludePatterns(envReader.getStringArray("BFR_TEST_EXCLUDE"))
			.withIncludeTags(envReader.getStringArray("BFR_TEST_TAGS"))
			.withExcludeTags(envReader.getStringArray("BFR_TEST_EXCLUDE_TAGS"))
			.build();
	}

	/**
	 * Create a new configuration with modified values
	 */
	public function modify():ConfigurationBuilder {
		return new ConfigurationBuilder().withFailFast(failFast)
			.withTimeout(timeoutMs)
			.withVerbose(verbose)
			.withParallel(parallel)
			.withMaxConcurrency(maxConcurrency)
			.withSeed(seed)
			.withIncludePatterns(includePatterns)
			.withExcludePatterns(excludePatterns)
			.withIncludeTags(includeTags)
			.withExcludeTags(excludeTags)
			.withCoverage(coverage)
			.withPerformance(performance)
			.withReporting(reporting)
			.withPlatform(platform);
	}

	/**
	 * Create a configuration builder
	 */
	public static function builder():ConfigurationBuilder {
		return new ConfigurationBuilder();
	}

	/**
	 * Validate configuration values and throw domain errors for invalid settings
	 */
	private function validate():Void {
		if (timeoutMs <= 0) {
			throw DomainError.invalidConfiguration("timeoutMs", timeoutMs, [">0"]);
		}

		if (maxConcurrency <= 0) {
			throw DomainError.invalidConfiguration("maxConcurrency", maxConcurrency, [">0"]);
		}

		if (seed < 0) {
			throw DomainError.invalidConfiguration("seed", seed, [">=0"]);
		}

		coverage.validate();
		performance.validate();
		reporting.validate();
		platform.validate();
	}

	private static function detectOptimalConcurrency():Int {
		#if sys
		try {
			var cpus = Sys.getCwd(); // Placeholder - would use actual CPU detection
			return 4; // Default conservative value
		} catch (e:Dynamic) {
			return 1;
		}
		#else
		return 1;
		#end
	}
}

/**
 * Builder for creating TestConfiguration instances
 */
class ConfigurationBuilder {
	public var failFast:Bool = false;
	public var timeoutMs:Float = 5000;
	public var verbose:Bool = false;
	public var parallel:Bool = false;
	public var maxConcurrency:Int = 1;
	public var seed:Int = 0;

	public var includePatterns:Array<String> = [];
	public var excludePatterns:Array<String> = [];
	public var includeTags:Array<String> = [];
	public var excludeTags:Array<String> = [];

	public var coverage:CoverageConfiguration = CoverageConfiguration.disabled();
	public var performance:PerformanceConfiguration = PerformanceConfiguration.disabled();
	public var reporting:ReportingConfiguration = ReportingConfiguration.console();
	public var platform:PlatformConfiguration = PlatformConfiguration.autoDetect();

	public function new() {}

	public function withFailFast(value:Bool):ConfigurationBuilder {
		this.failFast = value;
		return this;
	}

	public function withTimeout(milliseconds:Float):ConfigurationBuilder {
		this.timeoutMs = milliseconds;
		return this;
	}

	public function withVerbose(value:Bool):ConfigurationBuilder {
		this.verbose = value;
		return this;
	}

	public function withParallel(value:Bool):ConfigurationBuilder {
		this.parallel = value;
		return this;
	}

	public function withMaxConcurrency(value:Int):ConfigurationBuilder {
		this.maxConcurrency = value;
		return this;
	}

	public function withSeed(value:Int):ConfigurationBuilder {
		this.seed = value;
		return this;
	}

	public function withIncludePatterns(patterns:Array<String>):ConfigurationBuilder {
		this.includePatterns = patterns.copy();
		return this;
	}

	public function withExcludePatterns(patterns:Array<String>):ConfigurationBuilder {
		this.excludePatterns = patterns.copy();
		return this;
	}

	public function withIncludeTags(tags:Array<String>):ConfigurationBuilder {
		this.includeTags = tags.copy();
		return this;
	}

	public function withExcludeTags(tags:Array<String>):ConfigurationBuilder {
		this.excludeTags = tags.copy();
		return this;
	}

	public function withCoverage(config:CoverageConfiguration):ConfigurationBuilder {
		this.coverage = config;
		return this;
	}

	public function withPerformance(config:PerformanceConfiguration):ConfigurationBuilder {
		this.performance = config;
		return this;
	}

	public function withReporting(config:ReportingConfiguration):ConfigurationBuilder {
		this.reporting = config;
		return this;
	}

	public function withPlatform(config:PlatformConfiguration):ConfigurationBuilder {
		this.platform = config;
		return this;
	}

	public function build():TestConfiguration {
		return new TestConfiguration(this);
	}
}

/**
 * Configuration for test coverage collection and reporting
 */
class CoverageConfiguration {
	public final enabled:Bool;
	public final threshold:Float;
	public final includePatterns:Array<String>;
	public final excludePatterns:Array<String>;
	public final reportFormats:Array<CoverageFormat>;

	public function new(enabled:Bool, threshold:Float, includePatterns:Array<String>, excludePatterns:Array<String>, reportFormats:Array<CoverageFormat>) {
		this.enabled = enabled;
		this.threshold = threshold;
		this.includePatterns = includePatterns;
		this.excludePatterns = excludePatterns;
		this.reportFormats = reportFormats;
	}

	public static function disabled():CoverageConfiguration {
		return new CoverageConfiguration(false, 0, [], [], []);
	}

	public static function withThreshold(threshold:Float):CoverageConfiguration {
		return new CoverageConfiguration(true, threshold, [], [], [CoverageFormat.Console]);
	}

	public function validate():Void {
		if (enabled && (threshold < 0 || threshold > 100)) {
			throw DomainError.invalidConfiguration("coverage.threshold", threshold, ["0-100"]);
		}
	}
}

/**
 * Configuration for performance monitoring and budgets
 */
class PerformanceConfiguration {
	public final enabled:Bool;
	public final memoryBudgetMB:Float;
	public final executionBudgetMs:Float;
	public final trackAllocations:Bool;

	public function new(enabled:Bool, memoryBudgetMB:Float, executionBudgetMs:Float, trackAllocations:Bool) {
		this.enabled = enabled;
		this.memoryBudgetMB = memoryBudgetMB;
		this.executionBudgetMs = executionBudgetMs;
		this.trackAllocations = trackAllocations;
	}

	public static function disabled():PerformanceConfiguration {
		return new PerformanceConfiguration(false, 0, 0, false);
	}

	public static function withBudgets():PerformanceConfiguration {
		return new PerformanceConfiguration(true, 100, 30000, false);
	}

	public function validate():Void {
		if (enabled && memoryBudgetMB < 0) {
			throw DomainError.invalidConfiguration("performance.memoryBudgetMB", memoryBudgetMB, [">=0"]);
		}
		if (enabled && executionBudgetMs < 0) {
			throw DomainError.invalidConfiguration("performance.executionBudgetMs", executionBudgetMs, [">=0"]);
		}
	}
}

/**
 * Configuration for test result reporting
 */
class ReportingConfiguration {
	public final formats:Array<ReportFormat>;
	public final outputDirectory:String;
	public final includeStackTraces:Bool;
	public final colorOutput:Bool;

	public function new(formats:Array<ReportFormat>, outputDirectory:String, includeStackTraces:Bool, colorOutput:Bool) {
		this.formats = formats;
		this.outputDirectory = outputDirectory;
		this.includeStackTraces = includeStackTraces;
		this.colorOutput = colorOutput;
	}

	public static function console():ReportingConfiguration {
		return new ReportingConfiguration([ReportFormat.Console], "./test-results", true, true);
	}

	public static function json():ReportingConfiguration {
		return new ReportingConfiguration([ReportFormat.Json], "./test-results", true, false);
	}

	public function validate():Void {
		if (formats.length == 0) {
			throw DomainError.invalidConfiguration("reporting.formats", formats, ["at least one format"]);
		}
	}
}

/**
 * Configuration for platform-specific settings
 */
class PlatformConfiguration {
	public final name:String;
	public final environmentVariables:Map<String, String>;
	public final workingDirectory:String;

	public function new(name:String, environmentVariables:Map<String, String>, workingDirectory:String) {
		this.name = name;
		this.environmentVariables = environmentVariables;
		this.workingDirectory = workingDirectory;
	}

	public static function autoDetect():PlatformConfiguration {
		var platformName = detectPlatformName();
		var workingDir = detectWorkingDirectory();
		return new PlatformConfiguration(platformName, new Map(), workingDir);
	}

	public function validate():Void {
		if (name == null || name.length == 0) {
			throw DomainError.invalidConfiguration("platform.name", name, ["non-empty string"]);
		}
	}

	private static function detectPlatformName():String {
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

	private static function detectWorkingDirectory():String {
		#if sys
		return Sys.getCwd();
		#else
		return "./";
		#end
	}
}

/**
 * Helper for reading environment variables with type conversion
 */
class EnvironmentReader {
	public function new() {}

	public function getBool(key:String, defaultValue:Bool):Bool {
		var value = getEnv(key);
		if (value == null)
			return defaultValue;

		var lowerValue = value.toLowerCase();
		return lowerValue == "true" || lowerValue == "1" || lowerValue == "yes";
	}

	public function getInt(key:String, defaultValue:Int):Int {
		var value = getEnv(key);
		if (value == null)
			return defaultValue;

		var parsed = Std.parseInt(value);
		return parsed != null ? parsed : defaultValue;
	}

	public function getFloat(key:String, defaultValue:Float):Float {
		var value = getEnv(key);
		if (value == null)
			return defaultValue;

		var parsed = Std.parseFloat(value);
		return !Math.isNaN(parsed) ? parsed : defaultValue;
	}

	public function getString(key:String, defaultValue:String):String {
		var value = getEnv(key);
		return value != null ? value : defaultValue;
	}

	public function getStringArray(key:String):Array<String> {
		var value = getEnv(key);
		if (value == null)
			return [];

		return value.split(",").map(s -> s.trim()).filter(s -> s.length > 0);
	}

	private function getEnv(key:String):Null<String> {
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
}

/**
 * Supported coverage report formats
 */
enum CoverageFormat {
	Console;
	Html;
	Xml;
	Json;
}

/**
 * Supported test report formats
 */
enum ReportFormat {
	Console;
	Json;
	JUnit;
	Html;
	Minimal;
}
