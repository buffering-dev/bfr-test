package bfr.test.interfaces;

import bfr.async.Promise;
import bfr.test.application.ports.Ports;
import bfr.test.application.usecases.TestUseCases;
import bfr.test.core.domain.TestConfiguration;
import bfr.test.core.domain.TestResult;

/**
 * Main public interface for the bfr-test framework.
 * Provides a clean, type-safe API for test execution and management.
 */
class BfrTest {
	private static var compositionRoot:CompositionRoot;

	/**
	 * Create a test runner with the specified configuration.
	 * This is the main entry point for programmatic test execution.
	 */
	public static function createRunner(?config:TestConfiguration):TestRunner {
		if (config == null) {
			config = TestConfiguration.defaults();
		}

		ensureCompositionRoot();
		return new TestRunner(config, compositionRoot);
	}

	/**
	 * Create a simple test runner optimized for quick development testing.
	 * Uses sensible defaults and console output.
	 */
	public static function createQuickRunner():TestRunner {
		var config = TestConfiguration.forDevelopment();
		return createRunner(config);
	}

	/**
	 * Create a test runner optimized for CI/CD environments.
	 * Includes fail-fast, parallel execution, and coverage reporting.
	 */
	public static function createCIRunner():TestRunner {
		var config = TestConfiguration.forContinuousIntegration();
		return createRunner(config);
	}

	/**
	 * Run tests from a class instance with minimal setup.
	 * Convenient for quick test execution.
	 */
	public static function runQuick(testInstance:Dynamic):Promise<Bool> {
		var runner = createQuickRunner();
		runner.addCase(testInstance);
		return runner.run().then(summary -> summary.isSuccess());
	}

	/**
	 * Load configuration from multiple sources with precedence:
	 * 1. Command line arguments (highest priority)
	 * 2. Environment variables
	 * 3. Configuration file
	 * 4. Defaults (lowest priority)
	 */
	public static function loadConfiguration(?args:Array<String>, ?configFile:String):Promise<TestConfiguration> {
		ensureCompositionRoot();

		var sources:Array<ConfigurationSource> = [];

		if (args != null) {
			sources.push(ConfigurationSource.CommandLineArguments(args));
		}

		sources.push(ConfigurationSource.EnvironmentVariables);

		if (configFile != null) {
			sources.push(ConfigurationSource.ConfigurationFile(configFile));
		}

		sources.push(ConfigurationSource.Defaults);

		var useCase = new ManageConfigurationUseCase(compositionRoot.configurationPort);
		return useCase.loadConfiguration(sources);
	}

	/**
	 * Validate a configuration and get detailed feedback.
	 */
	public static function validateConfiguration(config:TestConfiguration):ValidationResult {
		ensureCompositionRoot();
		var useCase = new ManageConfigurationUseCase(compositionRoot.configurationPort);
		return useCase.validateConfiguration(config);
	}

	/**
	 * Discover tests from various sources without executing them.
	 */
	public static function discoverTests(source:TestSource):Promise<Array<TestSpecification>> {
		ensureCompositionRoot();
		var useCase = new DiscoverTestsUseCase(compositionRoot.discoveryPort, compositionRoot.resourcePort);
		return useCase.execute(source);
	}

	/**
	 * Get information about the current platform and capabilities.
	 */
	public static function getPlatformInfo():PlatformInfo {
		ensureCompositionRoot();
		return compositionRoot.platformPort.getPlatformInfo();
	}

	/**
	 * Initialize the framework with custom ports (for advanced users or testing).
	 */
	public static function initialize(customCompositionRoot:CompositionRoot):Void {
		compositionRoot = customCompositionRoot;
	}

	private static function ensureCompositionRoot():Void {
		if (compositionRoot == null) {
			compositionRoot = new CompositionRoot();
		}
	}
}

/**
 * High-level test runner that provides a fluent API for test execution.
 */
class TestRunner {
	final config:TestConfiguration;
	final compositionRoot:CompositionRoot;
	final testCases:Array<Dynamic>;
	final customReporters:Array<IReporter>;
	final testSources:Array<TestSource>;

	public function new(config:TestConfiguration, compositionRoot:CompositionRoot) {
		this.config = config;
		this.compositionRoot = compositionRoot;
		this.testCases = [];
		this.customReporters = [];
		this.testSources = [];
	}

	/**
	 * Add a test case instance to be executed.
	 * The instance should contain methods annotated with @Test.
	 */
	public function addCase(testInstance:Dynamic):TestRunner {
		testCases.push(testInstance);
		return this;
	}

	/**
	 * Add multiple test case instances.
	 */
	public function addCases(testInstances:Array<Dynamic>):TestRunner {
		for (instance in testInstances) {
			testCases.push(instance);
		}
		return this;
	}

	/**
	 * Add a test source for discovery-based execution.
	 */
	public function addSource(source:TestSource):TestRunner {
		testSources.push(source);
		return this;
	}

	/**
	 * Add a custom reporter to receive test events.
	 */
	public function addReporter(reporter:IReporter):TestRunner {
		customReporters.push(reporter);
		return this;
	}

	/**
	 * Execute all registered tests and return execution summary.
	 * Automatically handles exit codes for command-line usage.
	 */
	public function run():Promise<ExecutionSummary> {
		var promise = new Promise<ExecutionSummary>();

		// Validate configuration first
		var validation = BfrTest.validateConfiguration(config);
		if (!validation.isValid) {
			var errorMessage = "Configuration errors: " + validation.errors.map(e -> e.message).join(", ");
			promise.fail(new bfr.test.core.errors.DomainError(errorMessage, "configuration"));
			return promise;
		}

		executeTests().then(summary -> {
			// Handle exit code automatically for command-line usage
			var exitCode = summary.isSuccess() ? 0 : 1;
			#if (sys || nodejs)
			if (shouldAutoExit()) {
				Sys.exit(exitCode);
			}
			#end

			promise.fulfil(summary);
			return null;
		}).recover(error -> {
			trace('Test execution failed: ${error}');
			#if (sys || nodejs)
			if (shouldAutoExit()) {
				Sys.exit(1);
			}
			#end
			promise.fail(error);
			return null;
		});

		return promise;
	}

	/**
	 * Execute tests without automatic exit handling.
	 * Useful for embedding in larger applications.
	 */
	public function runWithoutExit():Promise<ExecutionSummary> {
		return executeTests();
	}

	/**
	 * Get a preview of what tests would be executed without running them.
	 */
	public function preview():Promise<Array<TestSpecification>> {
		return collectAllTestSpecifications();
	}

	private function executeTests():Promise<ExecutionSummary> {
		return collectAllTestSpecifications().flatMap(testSpecs -> {
			if (testSpecs.length == 0) {
				var summary = new ExecutionSummary(0, 0, 0, 0, 0, new bfr.test.core.domain.TestResult.Duration(0));
				return Promise.resolve(summary);
			}

			var testSource = new TestSource(TestSourceType.Class, "collected");
			var runUseCase = new RunTestSuiteUseCase(compositionRoot.discoveryPort, compositionRoot.executionPort, createCompositeReporter(),
				compositionRoot.configurationPort);

			return runUseCase.execute(testSource, config);
		});
	}

	private function collectAllTestSpecifications():Promise<Array<TestSpecification>> {
		var promise = new Promise<Array<TestSpecification>>();
		var allSpecs:Array<TestSpecification> = [];

		// Convert test case instances to specifications
		for (testCase in testCases) {
			var specs = convertInstanceToSpecs(testCase);
			allSpecs = allSpecs.concat(specs);
		}

		// Add discovered tests from sources
		if (testSources.length > 0) {
			var discoverUseCase = new DiscoverTestsUseCase(compositionRoot.discoveryPort, compositionRoot.resourcePort);
			discoverUseCase.executeMultiple(testSources).then(discoveredSpecs -> {
				allSpecs = allSpecs.concat(discoveredSpecs);
				promise.fulfil(allSpecs);
				return null;
			}).recover(error -> {
				promise.fail(error);
				return null;
			});
		} else {
			promise.fulfil(allSpecs);
		}

		return promise;
	}

	private function convertInstanceToSpecs(instance:Dynamic):Array<TestSpecification> {
		// This would use the existing macro system to extract test methods
		// For now, return a placeholder
		var className = Type.getClassName(Type.getClass(instance));
		var testId = new bfr.test.core.domain.TestResult.TestId(className, "placeholder");
		var metadata = new TestMetadata([], null, [], null, null);
		var implementation = new TestImplementation(instance, "placeholder", false);

		return [new TestSpecification(testId, metadata, implementation)];
	}

	private function createCompositeReporter():IReporter {
		// Create a composite reporter that forwards to all registered reporters
		return new CompositeReporter(getActiveReporters());
	}

	private function getActiveReporters():Array<IReporter> {
		var reporters:Array<IReporter> = [];

		// Add default reporters based on configuration
		switch (config.reporting.formats) {
			case formats if (formats.indexOf(ReportFormat.Console) >= 0):
				reporters.push(new bfr.test.infrastructure.reporters.ConsoleReporter(config));
			case formats if (formats.indexOf(ReportFormat.Json) >= 0):
				reporters.push(new bfr.test.infrastructure.reporters.JsonReporter(config));
			case _:
				// Default to console if no format specified
				reporters.push(new bfr.test.infrastructure.reporters.ConsoleReporter(config));
		}

		// Add custom reporters
		reporters = reporters.concat(customReporters);

		return reporters;
	}

	private function shouldAutoExit():Bool {
		// Don't auto-exit if we're in a test environment or embedded context
		#if test
		return false;
		#elseif nodejs
		// Check if we're the main module
		return untyped __js__("require.main === module");
		#elseif sys
		return true;
		#else
		return false;
		#end
	}
}

/**
 * Composition root that wires up all dependencies.
 * This is where the dependency injection happens.
 */
class CompositionRoot {
	public final discoveryPort:ITestDiscoveryPort;
	public final executionPort:ITestExecutionPort;
	public final reportingPort:IReportingPort;
	public final configurationPort:IConfigurationPort;
	public final platformPort:IPlatformPort;
	public final resourcePort:IResourcePort;

	public function new() {
		// Wire up infrastructure implementations
		this.platformPort = new bfr.test.infrastructure.platform.PlatformAdapter();
		this.resourcePort = new bfr.test.infrastructure.resources.ResourceAdapter();
		this.configurationPort = new bfr.test.infrastructure.config.ConfigurationAdapter();
		this.discoveryPort = new bfr.test.infrastructure.discovery.TestDiscoveryAdapter();
		this.executionPort = new bfr.test.infrastructure.execution.TestExecutionAdapter(platformPort);
		this.reportingPort = new bfr.test.infrastructure.reporting.ReportingAdapter();
	}
}

/**
 * Composite reporter that forwards events to multiple reporters.
 */
class CompositeReporter implements IReporter {
	final reporters:Array<IReporter>;

	public function new(reporters:Array<IReporter>) {
		this.reporters = reporters;
	}

	public function getName():String {
		return "CompositeReporter";
	}

	public function onTestRunStart(totalSuites:Int):Void {
		for (reporter in reporters) {
			reporter.onTestRunStart(totalSuites);
		}
	}

	public function onTestSuiteStart(suiteName:String, testCount:Int):Void {
		for (reporter in reporters) {
			reporter.onTestSuiteStart(suiteName, testCount);
		}
	}

	public function onTestComplete(result:TestResult):Void {
		for (reporter in reporters) {
			reporter.onTestComplete(result);
		}
	}

	public function onTestSuiteComplete(suiteName:String):Void {
		for (reporter in reporters) {
			reporter.onTestSuiteComplete(suiteName);
		}
	}

	public function onTestRunComplete(runResult:Dynamic):Void {
		for (reporter in reporters) {
			reporter.onTestRunComplete(runResult);
		}
	}
}

// Re-export commonly used types for convenience
typedef Assert = bfr.test.infrastructure.assertions.Assert;
typedef TestConfiguration = bfr.test.core.domain.TestConfiguration;
typedef TestResult = bfr.test.core.domain.TestResult;
typedef Duration = bfr.test.core.domain.TestResult.Duration;

// Legacy compatibility exports
typedef TestRunner = TestRunner;
typedef ConsoleReporter = bfr.test.infrastructure.reporters.ConsoleReporter;
typedef JsonReporter = bfr.test.infrastructure.reporters.JsonReporter;
