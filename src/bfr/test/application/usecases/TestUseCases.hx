package bfr.test.application.usecases;

import bfr.async.Promise;
import bfr.test.application.ports.Ports;
import bfr.test.core.domain.TestConfiguration;
import bfr.test.core.domain.TestResult;

/**
 * Use case for running a complete test suite.
 * Orchestrates test discovery, filtering, execution, and reporting.
 */
class RunTestSuiteUseCase {
	final discoveryPort:ITestDiscoveryPort;
	final executionPort:ITestExecutionPort;
	final reportingPort:IReportingPort;
	final configPort:IConfigurationPort;

	public function new(discoveryPort:ITestDiscoveryPort, executionPort:ITestExecutionPort, reportingPort:IReportingPort, configPort:IConfigurationPort) {
		this.discoveryPort = discoveryPort;
		this.executionPort = executionPort;
		this.reportingPort = reportingPort;
		this.configPort = configPort;
	}

	/**
	 * Execute the complete test suite with the given configuration
	 */
	public function execute(testSource:TestSource, config:TestConfiguration):Promise<ExecutionSummary> {
		var promise = new Promise<ExecutionSummary>();

		// Validate configuration first
		var configIssues = configPort.validateConfiguration(config);
		var configErrors = configIssues.filter(issue -> issue.severity == IssueSeverity.Error);

		if (configErrors.length > 0) {
			var errorMessage = "Configuration errors: " + configErrors.map(e -> e.message).join(", ");
			promise.fail(new bfr.test.core.errors.DomainError(errorMessage, "configuration"));
			return promise;
		}

		// Report configuration warnings
		var configWarnings = configIssues.filter(issue -> issue.severity == IssueSeverity.Warning);
		for (warning in configWarnings) {
			reportingPort.reportIssue(new ExecutionIssue(IssueType.Configuration, warning.message));
		}

		discoverAndExecuteTests(testSource, config).then(summary -> {
			promise.fulfil(summary);
			return null;
		}).recover(error -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	private function discoverAndExecuteTests(testSource:TestSource, config:TestConfiguration):Promise<ExecutionSummary> {
		var promise = new Promise<ExecutionSummary>();

		discoveryPort.discoverTests(testSource).then(discoveredTests -> {
			var filteredTests = discoveryPort.filterTests(discoveredTests, config);
			var testGroups = discoveryPort.organizeTests(filteredTests, config);

			return reportingPort.reportExecutionStart(config, filteredTests.length).flatMap(_ -> executeTestGroups(testGroups, config));
		}).then(allResults -> {
			var summary = createExecutionSummary(allResults, config);
			return reportingPort.reportExecutionCompletion(allResults, summary).then(_ -> summary);
		}).then(summary -> {
			promise.fulfil(summary);
			return null;
		}).recover(error -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	private function executeTestGroups(groups:Array<TestGroup>, config:TestConfiguration):Promise<Array<TestResult>> {
		var promise = new Promise<Array<TestResult>>();
		var allResults:Array<TestResult> = [];

		executeGroupsSequentially(groups, allResults, config).then(_ -> {
			promise.fulfil(allResults);
			return null;
		}).recover(error -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	private function executeGroupsSequentially(groups:Array<TestGroup>, results:Array<TestResult>, config:TestConfiguration):Promise<Void> {
		if (groups.length == 0) {
			return Promise.resolve(null);
		}

		var group = groups[0];
		var remainingGroups = groups.slice(1);

		return executeTestGroup(group, config).flatMap(groupResults -> {
			results = results.concat(groupResults);

			// Check fail-fast condition
			if (config.failFast && hasFailures(groupResults)) {
				return Promise.resolve(null);
			}

			return executeGroupsSequentially(remainingGroups, results, config);
		});
	}

	private function executeTestGroup(group:TestGroup, config:TestConfiguration):Promise<Array<TestResult>> {
		return switch (group.executionMode) {
			case Sequential:
				executeTestsSequentially(group.tests, config);
			case Parallel(maxConcurrency):
				executeTestsInParallel(group.tests, config, maxConcurrency);
			case Isolated:
				executeTestsInIsolation(group.tests, config);
		};
	}

	private function executeTestsSequentially(tests:Array<TestSpecification>, config:TestConfiguration):Promise<Array<TestResult>> {
		var promise = new Promise<Array<TestResult>>();
		var results:Array<TestResult> = [];

		executeTestsSequentiallyRecursive(tests, results, config).then(_ -> {
			promise.fulfil(results);
			return null;
		}).recover(error -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	private function executeTestsSequentiallyRecursive(tests:Array<TestSpecification>, results:Array<TestResult>, config:TestConfiguration):Promise<Void> {
		if (tests.length == 0) {
			return Promise.resolve(null);
		}

		var test = tests[0];
		var remainingTests = tests.slice(1);

		return executionPort.executeTest(test, config).flatMap(result -> {
			results.push(result);
			reportingPort.reportTestCompletion(result);

			// Check fail-fast condition
			if (config.failFast && (result.isFailure() || result.isError())) {
				return Promise.resolve(null);
			}

			return executeTestsSequentiallyRecursive(remainingTests, results, config);
		});
	}

	private function executeTestsInParallel(tests:Array<TestSpecification>, config:TestConfiguration, maxConcurrency:Int):Promise<Array<TestResult>> {
		// For now, implement as sequential - parallel execution would require more complex coordination
		return executeTestsSequentially(tests, config);
	}

	private function executeTestsInIsolation(tests:Array<TestSpecification>, config:TestConfiguration):Promise<Array<TestResult>> {
		// Isolation would require process-level separation - implement as sequential for now
		return executeTestsSequentially(tests, config);
	}

	private function hasFailures(results:Array<TestResult>):Bool {
		for (result in results) {
			if (result.isFailure() || result.isError()) {
				return true;
			}
		}
		return false;
	}

	private function createExecutionSummary(results:Array<TestResult>, config:TestConfiguration):ExecutionSummary {
		var passed = 0;
		var failed = 0;
		var skipped = 0;
		var errors = 0;
		var totalDuration = new bfr.test.core.domain.TestResult.Duration(0);

		for (result in results) {
			switch (result.outcome) {
				case Passed:
					passed++;
				case Failed:
					failed++;
				case Skipped:
					skipped++;
				case Error | Timeout:
					errors++;
			}
			totalDuration = totalDuration.add(result.duration);
		}

		return new ExecutionSummary(results.length, passed, failed, skipped, errors, totalDuration);
	}
}

/**
 * Use case for discovering tests from various sources
 */
class DiscoverTestsUseCase {
	final discoveryPort:ITestDiscoveryPort;
	final resourcePort:IResourcePort;

	public function new(discoveryPort:ITestDiscoveryPort, resourcePort:IResourcePort) {
		this.discoveryPort = discoveryPort;
		this.resourcePort = resourcePort;
	}

	/**
	 * Discover all tests from the given source
	 */
	public function execute(source:TestSource):Promise<Array<TestSpecification>> {
		return discoveryPort.discoverTests(source);
	}

	/**
	 * Discover tests from multiple sources
	 */
	public function executeMultiple(sources:Array<TestSource>):Promise<Array<TestSpecification>> {
		var promise = new Promise<Array<TestSpecification>>();
		var allTests:Array<TestSpecification> = [];

		discoverFromSourcesRecursive(sources, allTests).then(_ -> {
			promise.fulfil(allTests);
			return null;
		}).recover(error -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	private function discoverFromSourcesRecursive(sources:Array<TestSource>, allTests:Array<TestSpecification>):Promise<Void> {
		if (sources.length == 0) {
			return Promise.resolve(null);
		}

		var source = sources[0];
		var remainingSources = sources.slice(1);

		return discoveryPort.discoverTests(source).flatMap(tests -> {
			allTests = allTests.concat(tests);
			return discoverFromSourcesRecursive(remainingSources, allTests);
		});
	}
}

/**
 * Use case for validating and managing test configuration
 */
class ManageConfigurationUseCase {
	final configPort:IConfigurationPort;

	public function new(configPort:IConfigurationPort) {
		this.configPort = configPort;
	}

	/**
	 * Load configuration from multiple sources with precedence
	 */
	public function loadConfiguration(sources:Array<ConfigurationSource>):Promise<TestConfiguration> {
		return configPort.loadConfiguration(sources);
	}

	/**
	 * Validate configuration and return detailed feedback
	 */
	public function validateConfiguration(config:TestConfiguration):ValidationResult {
		var issues = configPort.validateConfiguration(config);
		var errors = issues.filter(issue -> issue.severity == IssueSeverity.Error);
		var warnings = issues.filter(issue -> issue.severity == IssueSeverity.Warning);
		var infos = issues.filter(issue -> issue.severity == IssueSeverity.Info);

		return new ValidationResult(errors.length == 0, errors, warnings, infos);
	}

	/**
	 * Create a configuration template for users
	 */
	public function createConfigurationTemplate(environment:ConfigurationEnvironment):TestConfiguration {
		return switch (environment) {
			case Development:
				TestConfiguration.forDevelopment();
			case ContinuousIntegration:
				TestConfiguration.forContinuousIntegration();
			case Production:
				TestConfiguration.defaults();
		};
	}

	/**
	 * Save configuration to specified destination
	 */
	public function saveConfiguration(config:TestConfiguration, destination:ConfigurationDestination):Promise<Void> {
		return configPort.saveConfiguration(config, destination);
	}
}

/**
 * Result of configuration validation
 */
class ValidationResult {
	public final isValid:Bool;
	public final errors:Array<ConfigurationIssue>;
	public final warnings:Array<ConfigurationIssue>;
	public final infos:Array<ConfigurationIssue>;

	public function new(isValid:Bool, errors:Array<ConfigurationIssue>, warnings:Array<ConfigurationIssue>, infos:Array<ConfigurationIssue>) {
		this.isValid = isValid;
		this.errors = errors;
		this.warnings = warnings;
		this.infos = infos;
	}

	public function hasIssues():Bool {
		return errors.length > 0 || warnings.length > 0;
	}

	public function getAllIssues():Array<ConfigurationIssue> {
		return errors.concat(warnings).concat(infos);
	}
}

/**
 * Configuration environments
 */
enum ConfigurationEnvironment {
	Development;
	ContinuousIntegration;
	Production;
}
