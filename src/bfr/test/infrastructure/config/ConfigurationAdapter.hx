package bfr.test.infrastructure.config;

import bfr.async.Promise;
import bfr.test.application.ports.Ports;
import bfr.test.core.domain.TestConfiguration;

/**
 * Configuration adapter that loads and validates test configuration.
 * Implements IConfigurationPort for the infrastructure layer.
 */
class ConfigurationAdapter implements IConfigurationPort {
	public function new() {}

	public function loadConfiguration(sources:Array<ConfigurationSource>):Promise<TestConfiguration> {
		var promise = new Promise<TestConfiguration>();

		// Start with default configuration
		var builder = TestConfiguration.builder();

		// Apply sources in reverse order (lowest priority first)
		var reversedSources = sources.copy();
		reversedSources.reverse();

		applyConfigurationSources(builder, reversedSources).then(finalBuilder -> {
			try {
				var config = finalBuilder.build();
				promise.fulfil(config);
			} catch (e:Dynamic) {
				promise.fail(e);
			}
			return null;
		}).recover(error -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	public function validateConfiguration(config:TestConfiguration):Array<ConfigurationIssue> {
		var issues:Array<ConfigurationIssue> = [];

		// Validate timeout
		if (config.timeoutMs <= 0) {
			issues.push(new ConfigurationIssue(IssueSeverity.Error, "timeoutMs", "Timeout must be positive", "Set timeout to a value greater than 0"));
		} else if (config.timeoutMs > 300000) { // 5 minutes
			issues.push(new ConfigurationIssue(IssueSeverity.Warning, "timeoutMs", "Timeout is very large (>5 minutes)",
				"Consider reducing timeout for faster feedback"));
		}

		// Validate concurrency
		if (config.parallel && config.maxConcurrency <= 0) {
			issues.push(new ConfigurationIssue(IssueSeverity.Error, "maxConcurrency", "Max concurrency must be positive when parallel is enabled",
				"Set maxConcurrency to a positive value"));
		}

		if (config.maxConcurrency > 16) {
			issues.push(new ConfigurationIssue(IssueSeverity.Warning, "maxConcurrency", "Very high concurrency may cause resource contention",
				"Consider reducing maxConcurrency for better stability"));
		}

		// Validate coverage configuration
		if (config.coverage.enabled && config.coverage.threshold > 100) {
			issues.push(new ConfigurationIssue(IssueSeverity.Error, "coverage.threshold", "Coverage threshold cannot exceed 100%",
				"Set threshold between 0 and 100"));
		}

		// Validate performance configuration
		if (config.performance.enabled) {
			if (config.performance.memoryBudgetMB < 0) {
				issues.push(new ConfigurationIssue(IssueSeverity.Error, "performance.memoryBudgetMB", "Memory budget cannot be negative",
					"Set memory budget to 0 (disabled) or positive value"));
			}

			if (config.performance.executionBudgetMs < 0) {
				issues.push(new ConfigurationIssue(IssueSeverity.Error, "performance.executionBudgetMs", "Execution budget cannot be negative",
					"Set execution budget to 0 (disabled) or positive value"));
			}
		}

		// Validate reporting configuration
		if (config.reporting.formats.length == 0) {
			issues.push(new ConfigurationIssue(IssueSeverity.Error, "reporting.formats", "At least one report format must be specified",
				"Add a report format like Console or Json"));
		}

		// Check for conflicting settings
		if (config.failFast && config.parallel) {
			issues.push(new ConfigurationIssue(IssueSeverity.Info, "failFast+parallel",
				"Fail-fast with parallel execution may not stop all tests immediately", "Consider sequential execution if immediate stopping is critical"));
		}

		return issues;
	}

	public function saveConfiguration(config:TestConfiguration, destination:ConfigurationDestination):Promise<Void> {
		var promise = new Promise<Void>();

		var configData = serializeConfiguration(config);

		switch (destination) {
			case File(path):
				writeConfigFile(path, configData).then(_ -> {
					promise.fulfil(null);
					return null;
				}).recover(error -> {
					promise.fail(error);
					return null;
				});

			case EnvironmentFile(path):
				writeEnvironmentFile(path, config).then(_ -> {
					promise.fulfil(null);
					return null;
				}).recover(error -> {
					promise.fail(error);
					return null;
				});

			case StandardOutput:
				outputConfigToConsole(configData);
				promise.fulfil(null);
		}

		return promise;
	}

	private function applyConfigurationSources(builder:bfr.test.core.domain.TestConfiguration.ConfigurationBuilder,
			sources:Array<ConfigurationSource>):Promise<bfr.test.core.domain.TestConfiguration.ConfigurationBuilder> {
		var promise = new Promise<bfr.test.core.domain.TestConfiguration.ConfigurationBuilder>();

		if (sources.length == 0) {
			promise.fulfil(builder);
			return promise;
		}

		var source = sources[0];
		var remainingSources = sources.slice(1);

		applyConfigurationSource(builder, source).flatMap(updatedBuilder -> {
			return applyConfigurationSources(updatedBuilder, remainingSources);
		}).then(finalBuilder -> {
			promise.fulfil(finalBuilder);
			return null;
		}).recover(error -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	private function applyConfigurationSource(builder:bfr.test.core.domain.TestConfiguration.ConfigurationBuilder,
			source:ConfigurationSource):Promise<bfr.test.core.domain.TestConfiguration.ConfigurationBuilder> {
		return switch (source) {
			case Defaults:
				Promise.resolve(builder); // Defaults already applied

			case EnvironmentVariables:
				applyEnvironmentVariables(builder);

			case CommandLineArguments(args):
				applyCommandLineArguments(builder, args);

			case ConfigurationFile(path):
				loadConfigurationFile(builder, path);
		};
	}

	private function applyEnvironmentVariables(builder:bfr.test.core.domain.TestConfiguration.ConfigurationBuilder):Promise<bfr.test.core.domain.TestConfiguration.ConfigurationBuilder> {
		var envReader = new bfr.test.core.domain.TestConfiguration.EnvironmentReader();

		// Read environment variables and apply to builder
		if (getEnv("BFR_TEST_FAIL_FAST") != null) {
			builder.withFailFast(envReader.getBool("BFR_TEST_FAIL_FAST", false));
		}

		if (getEnv("BFR_TEST_TIMEOUT") != null) {
			builder.withTimeout(envReader.getFloat("BFR_TEST_TIMEOUT", 5000));
		}

		if (getEnv("BFR_TEST_VERBOSE") != null) {
			builder.withVerbose(envReader.getBool("BFR_TEST_VERBOSE", false));
		}

		if (getEnv("BFR_TEST_PARALLEL") != null) {
			builder.withParallel(envReader.getBool("BFR_TEST_PARALLEL", false));
		}

		if (getEnv("BFR_TEST_SEED") != null) {
			builder.withSeed(envReader.getInt("BFR_TEST_SEED", Std.random(999999)));
		}

		var includePatterns = envReader.getStringArray("BFR_TEST_INCLUDE");
		if (includePatterns.length > 0) {
			builder.withIncludePatterns(includePatterns);
		}

		var excludePatterns = envReader.getStringArray("BFR_TEST_EXCLUDE");
		if (excludePatterns.length > 0) {
			builder.withExcludePatterns(excludePatterns);
		}

		var includeTags = envReader.getStringArray("BFR_TEST_TAGS");
		if (includeTags.length > 0) {
			builder.withIncludeTags(includeTags);
		}

		var excludeTags = envReader.getStringArray("BFR_TEST_EXCLUDE_TAGS");
		if (excludeTags.length > 0) {
			builder.withExcludeTags(excludeTags);
		}

		return Promise.resolve(builder);
	}

	private function applyCommandLineArguments(builder:bfr.test.core.domain.TestConfiguration.ConfigurationBuilder,
			args:Array<String>):Promise<bfr.test.core.domain.TestConfiguration.ConfigurationBuilder> {
		// Simple command line parsing
		var i = 0;
		while (i < args.length) {
			var arg = args[i];

			switch (arg) {
				case "--fail-fast":
					builder.withFailFast(true);

				case "--verbose" | "-v":
					builder.withVerbose(true);

				case "--parallel":
					builder.withParallel(true);

				case "--timeout":
					if (i + 1 < args.length) {
						var timeout = Std.parseFloat(args[i + 1]);
						if (!Math.isNaN(timeout)) {
							builder.withTimeout(timeout);
						}
						i++;
					}

				case "--seed":
					if (i + 1 < args.length) {
						var seed = Std.parseInt(args[i + 1]);
						if (seed != null) {
							builder.withSeed(seed);
						}
						i++;
					}

				case "--include":
					if (i + 1 < args.length) {
						builder.withIncludePatterns([args[i + 1]]);
						i++;
					}

				case "--exclude":
					if (i + 1 < args.length) {
						builder.withExcludePatterns([args[i + 1]]);
						i++;
					}

				case "--tags":
					if (i + 1 < args.length) {
						var tags = args[i + 1].split(",").map(s -> s.trim());
						builder.withIncludeTags(tags);
						i++;
					}

				case _:
					// Ignore unknown arguments
			}

			i++;
		}

		return Promise.resolve(builder);
	}

	private function loadConfigurationFile(builder:bfr.test.core.domain.TestConfiguration.ConfigurationBuilder,
			path:String):Promise<bfr.test.core.domain.TestConfiguration.ConfigurationBuilder> {
		var promise = new Promise<bfr.test.core.domain.TestConfiguration.ConfigurationBuilder>();

		#if sys
		try {
			if (!sys.FileSystem.exists(path)) {
				// File doesn't exist, use current builder
				promise.fulfil(builder);
				return promise;
			}

			var content = sys.io.File.getContent(path);
			var configData = haxe.Json.parse(content);

			// Apply configuration from JSON
			if (Reflect.hasField(configData, "failFast")) {
				builder.withFailFast(Reflect.field(configData, "failFast"));
			}

			if (Reflect.hasField(configData, "timeout")) {
				builder.withTimeout(Reflect.field(configData, "timeout"));
			}

			if (Reflect.hasField(configData, "verbose")) {
				builder.withVerbose(Reflect.field(configData, "verbose"));
			}

			if (Reflect.hasField(configData, "parallel")) {
				builder.withParallel(Reflect.field(configData, "parallel"));
			}

			if (Reflect.hasField(configData, "seed")) {
				builder.withSeed(Reflect.field(configData, "seed"));
			}

			if (Reflect.hasField(configData, "includePatterns")) {
				var patterns:Array<String> = Reflect.field(configData, "includePatterns");
				builder.withIncludePatterns(patterns);
			}

			if (Reflect.hasField(configData, "excludePatterns")) {
				var patterns:Array<String> = Reflect.field(configData, "excludePatterns");
				builder.withExcludePatterns(patterns);
			}

			if (Reflect.hasField(configData, "includeTags")) {
				var tags:Array<String> = Reflect.field(configData, "includeTags");
				builder.withIncludeTags(tags);
			}

			if (Reflect.hasField(configData, "excludeTags")) {
				var tags:Array<String> = Reflect.field(configData, "excludeTags");
				builder.withExcludeTags(tags);
			}

			promise.fulfil(builder);
		} catch (e:Dynamic) {
			promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to load configuration file: ${path}', "loadConfigurationFile", "file-system",
				false, e));
		}
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("File system access not available on this platform", "loadConfigurationFile", "file-system"));
		#end

		return promise;
	}

	private function writeConfigFile(path:String, configData:Dynamic):Promise<Void> {
		var promise = new Promise<Void>();

		#if sys
		try {
			var jsonString = haxe.Json.stringify(configData, null, "  ");
			sys.io.File.saveContent(path, jsonString);
			promise.fulfil(null);
		} catch (e:Dynamic) {
			promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to write configuration file: ${path}', "writeConfigFile", "file-system", false,
				e));
		}
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("File system access not available on this platform", "writeConfigFile", "file-system"));
		#end

		return promise;
	}

	private function writeEnvironmentFile(path:String, config:TestConfiguration):Promise<Void> {
		var promise = new Promise<Void>();

		var envContent = generateEnvironmentFile(config);

		#if sys
		try {
			sys.io.File.saveContent(path, envContent);
			promise.fulfil(null);
		} catch (e:Dynamic) {
			promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to write environment file: ${path}', "writeEnvironmentFile", "file-system",
				false, e));
		}
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("File system access not available on this platform", "writeEnvironmentFile", "file-system"));
		#end

		return promise;
	}

	private function serializeConfiguration(config:TestConfiguration):Dynamic {
		return {
			failFast: config.failFast,
			timeout: config.timeoutMs,
			verbose: config.verbose,
			parallel: config.parallel,
			maxConcurrency: config.maxConcurrency,
			seed: config.seed,
			includePatterns: config.includePatterns,
			excludePatterns: config.excludePatterns,
			includeTags: config.includeTags,
			excludeTags: config.excludeTags,
			coverage: {
				enabled: config.coverage.enabled,
				threshold: config.coverage.threshold
			},
			performance: {
				enabled: config.performance.enabled,
				memoryBudgetMB: config.performance.memoryBudgetMB,
				executionBudgetMs: config.performance.executionBudgetMs
			},
			reporting: {
				formats: config.reporting.formats.map(f -> f.getName()),
				outputDirectory: config.reporting.outputDirectory,
				colorOutput: config.reporting.colorOutput
			},
			platform: {
				name: config.platform.name
			}
		};
	}

	private function generateEnvironmentFile(config:TestConfiguration):String {
		var lines:Array<String> = [];
		lines.push("# bfr-test environment configuration");
		lines.push("# Generated automatically - modify as needed");
		lines.push("");

		lines.push('BFR_TEST_FAIL_FAST=${config.failFast}');
		lines.push('BFR_TEST_TIMEOUT=${config.timeoutMs}');
		lines.push('BFR_TEST_VERBOSE=${config.verbose}');
		lines.push('BFR_TEST_PARALLEL=${config.parallel}');
		lines.push('BFR_TEST_SEED=${config.seed}');

		if (config.includePatterns.length > 0) {
			lines.push('BFR_TEST_INCLUDE=${config.includePatterns.join(",")}');
		}

		if (config.excludePatterns.length > 0) {
			lines.push('BFR_TEST_EXCLUDE=${config.excludePatterns.join(",")}');
		}

		if (config.includeTags.length > 0) {
			lines.push('BFR_TEST_TAGS=${config.includeTags.join(",")}');
		}

		if (config.excludeTags.length > 0) {
			lines.push('BFR_TEST_EXCLUDE_TAGS=${config.excludeTags.join(",")}');
		}

		return lines.join("\n") + "\n";
	}

	private function outputConfigToConsole(configData:Dynamic):Void {
		var jsonString = haxe.Json.stringify(configData, null, "  ");
		#if sys
		Sys.println(jsonString);
		#elseif js
		untyped console.log(jsonString);
		#else
		trace(jsonString);
		#end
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
