package bfr.test.runner;

import bfr.async.Promise;
import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.annotations.TestInfo;
import bfr.test.execution.TestContext;
import bfr.test.reporters.Reporter;
import bfr.test.runner.TestExecutor;

/**
 * Configuration for test execution
 */
class TestRunConfig {
	public final patterns:Array<EReg>;
	public final tags:Array<String>;
	public final excludeTags:Array<String>;
	public final failFast:Bool;
	public final timeout:Float;
	public final coverage:Bool;
	public final seed:Int;
	public final verbose:Bool;

	public function new(?patterns:Array<String>, ?tags:Array<String>, ?excludeTags:Array<String>, failFast:Bool = false, timeout:Float = 5000,
			coverage:Bool = false, ?seed:Int, verbose:Bool = false) {
		this.patterns = patterns != null ? patterns.map(p -> new EReg(p, "i")) : [];
		this.tags = tags != null ? tags : [];
		this.excludeTags = excludeTags != null ? excludeTags : [];
		this.failFast = failFast;
		this.timeout = timeout;
		this.coverage = coverage;
		this.seed = seed != null ? seed : Std.random(999999);
		this.verbose = verbose;
	}
}

/**
 * Main test suite runner
 */
class TestRunner {
	final config:TestRunConfig;
	final executor:TestExecutor;
	final reporters:Array<Reporter>;
	final testSuites:Array<TestSuite>;

	public function new(config:TestRunConfig, platformName:String) {
		this.config = config;
		this.executor = new TestExecutor(platformName, config.coverage);
		this.reporters = [];
		this.testSuites = [];
	}

	/**
	 * Add a reporter to receive test results
	 */
	public function addReporter(reporter:Reporter):Void {
		reporters.push(reporter);
	}

	/**
	 * Add a test suite to be executed
	 */
	public function addTestSuite(suite:TestSuite):Void {
		testSuites.push(suite);
	}

	/**
	 * Run all registered test suites
	 */
	public function run():Promise<TestRunResult> {
		var promise = new Promise<TestRunResult>();
		var allResults:Array<TestResult> = [];
		var startTime = haxe.Timer.stamp() * 1000;

		// Notify reporters that testing is starting
		for (reporter in reporters) {
			reporter.onTestRunStart(testSuites.length);
		}

		runSuites(testSuites, allResults).then((_) -> {
			var endTime = haxe.Timer.stamp() * 1000;
			var runResult = new TestRunResult(allResults, endTime - startTime);

			// Notify reporters that testing is complete
			for (reporter in reporters) {
				reporter.onTestRunComplete(runResult);
			}

			promise.fulfil(runResult);
			return null;
		}).recover((error) -> {
			promise.fail(error);
			return null;
		});

		return promise;
	}

	function runSuites(suites:Array<TestSuite>, results:Array<TestResult>):Promise<Bool> {
		if (suites.length == 0) {
			return Promise.resolve(true);
		}

		var suite = suites[0];
		var remainingSuites = suites.slice(1);

		return runSuite(suite, results).flatMap((_) -> {
			// Check fail-fast condition
			if (config.failFast && hasFailures(results)) {
				return Promise.resolve(true);
			}
			return runSuites(remainingSuites, results);
		});
	}

	function runSuite(suite:TestSuite, results:Array<TestResult>):Promise<Bool> {
		// Notify reporters
		for (reporter in reporters) {
			reporter.onTestSuiteStart(suite.name, suite.tests.length);
		}

		var filteredTests = filterTests(suite.tests);

		return runTests(suite.instance, filteredTests, results).then((_) -> {
			// Notify reporters
			for (reporter in reporters) {
				reporter.onTestSuiteComplete(suite.name);
			}
			return true;
		});
	}

	function runTests(instance:Dynamic, tests:Array<TestInfo>, results:Array<TestResult>):Promise<Bool> {
		if (tests.length == 0) {
			return Promise.resolve(true);
		}

		var test = tests[0];
		var remainingTests = tests.slice(1);

		return runSingleTest(instance, test, results).flatMap((_) -> {
			// Check fail-fast condition
			if (config.failFast && hasFailures(results)) {
				return Promise.resolve(true);
			}
			return runTests(instance, remainingTests, results);
		});
	}

	function runSingleTest(instance:Dynamic, testInfo:TestInfo, results:Array<TestResult>):Promise<Bool> {
		var promise = new Promise<Bool>();

		var context = new DefaultTestContext(testInfo);

		// Check dependencies
		if (testInfo.hasDependencies() && !checkDependencies(testInfo, results)) {
			var result = new TestResult(testInfo.getFullName(), TestStatus.Skipped, 0, executor.platformName, testInfo.tags,
				"Skipped due to failed dependencies");
			results.push(result);
			notifyResult(result);
			promise.fulfil(true);
			return promise;
		}

		// Execute test
		if (testInfo.isAsync) {
			executor.executeAsync(instance, testInfo, context).then((result) -> {
				results.push(result);
				notifyResult(result);
				promise.fulfil(true);
				return null;
			}).recover((error) -> {
				promise.fail(error);
				return null;
			});
		} else {
			var result = executor.executeSync(instance, testInfo, context);
			results.push(result);
			notifyResult(result);
			promise.fulfil(true);
		}

		return promise;
	}

	function filterTests(tests:Array<TestInfo>):Array<TestInfo> {
		return tests.filter(test -> {
			// Skip if marked for skipping
			if (test.skip)
				return false;

			// Filter by patterns
			if (config.patterns.length > 0) {
				var matches = false;
				for (pattern in config.patterns) {
					if (pattern.match(test.methodName)) {
						matches = true;
						break;
					}
				}
				if (!matches)
					return false;
			}

			// Filter by tags
			if (config.tags.length > 0) {
				var hasRequiredTag = false;
				for (tag in config.tags) {
					if (test.hasTag(tag)) {
						hasRequiredTag = true;
						break;
					}
				}
				if (!hasRequiredTag)
					return false;
			}

			// Exclude by tags
			if (config.excludeTags.length > 0) {
				for (tag in config.excludeTags) {
					if (test.hasTag(tag)) {
						return false;
					}
				}
			}

			return true;
		});
	}

	function checkDependencies(testInfo:TestInfo, results:Array<TestResult>):Bool {
		for (dependency in testInfo.dependencies) {
			var found = false;
			for (result in results) {
				if (result.name == dependency) {
					found = true;
					if (result.status != TestStatus.Passed) {
						return false;
					}
					break;
				}
			}
			if (!found)
				return false;
		}
		return true;
	}

	function hasFailures(results:Array<TestResult>):Bool {
		for (result in results) {
			if (result.status == TestStatus.Failed || result.status == TestStatus.Error) {
				return true;
			}
		}
		return false;
	}

	function notifyResult(result:TestResult):Void {
		for (reporter in reporters) {
			reporter.onTestComplete(result);
		}
	}
}

/**
 * Represents a test suite with its instance and test methods
 */
class TestSuite {
	public final name:String;
	public final instance:Dynamic;
	public final tests:Array<TestInfo>;

	public function new(name:String, instance:Dynamic, tests:Array<TestInfo>) {
		this.name = name;
		this.instance = instance;
		this.tests = tests;
	}
}

/**
 * Result of a complete test run
 */
class TestRunResult {
	public final results:Array<TestResult>;
	public final totalDuration:Float;
	public final passed:Int;
	public final failed:Int;
	public final errors:Int;
	public final skipped:Int;
	public final total:Int;

	public function new(results:Array<TestResult>, totalDuration:Float) {
		this.results = results;
		this.totalDuration = totalDuration;
		this.total = results.length;

		var passed = 0;
		var failed = 0;
		var errors = 0;
		var skipped = 0;

		for (result in results) {
			switch (result.status) {
				case Passed:
					passed++;
				case Failed:
					failed++;
				case Error:
					errors++;
				case Skipped:
					skipped++;
				case Timeout:
					errors++;
				case _:
			}
		}

		this.passed = passed;
		this.failed = failed;
		this.errors = errors;
		this.skipped = skipped;
	}

	public function isSuccess():Bool {
		return failed == 0 && errors == 0;
	}
}
