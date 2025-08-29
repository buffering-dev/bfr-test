package bfr.test.core.domain;

/**
 * Core domain model for test execution results.
 * Immutable value object representing the outcome of a single test.
 */
class TestResult {
	public final testId:TestId;
	public final outcome:TestOutcome;
	public final duration:Duration;
	public final executionContext:ExecutionContext;
	public final evidence:Array<TestEvidence>;
	public final timestamp:Float;

	public function new(testId:TestId, outcome:TestOutcome, duration:Duration, executionContext:ExecutionContext, ?evidence:Array<TestEvidence>) {
		this.testId = testId;
		this.outcome = outcome;
		this.duration = duration;
		this.executionContext = executionContext;
		this.evidence = evidence != null ? evidence : [];
		this.timestamp = haxe.Timer.stamp() * 1000;
	}

	/**
	 * Create a passed test result
	 */
	public static function passed(testId:TestId, duration:Duration, executionContext:ExecutionContext):TestResult {
		return new TestResult(testId, TestOutcome.Passed, duration, executionContext);
	}

	/**
	 * Create a failed test result with failure evidence
	 */
	public static function failed(testId:TestId, duration:Duration, executionContext:ExecutionContext, evidence:Array<TestEvidence>):TestResult {
		return new TestResult(testId, TestOutcome.Failed, duration, executionContext, evidence);
	}

	/**
	 * Create a skipped test result with reason
	 */
	public static function skipped(testId:TestId, reason:String, executionContext:ExecutionContext):TestResult {
		var evidence = [TestEvidence.skip(reason)];
		return new TestResult(testId, TestOutcome.Skipped, Duration.zero(), executionContext, evidence);
	}

	/**
	 * Create an error result from an exception
	 */
	public static function error(testId:TestId, duration:Duration, executionContext:ExecutionContext, error:Dynamic):TestResult {
		var evidence = [TestEvidence.error(error)];
		return new TestResult(testId, TestOutcome.Error, duration, executionContext, evidence);
	}

	/**
	 * Check if this test passed
	 */
	public function isSuccess():Bool {
		return outcome == TestOutcome.Passed;
	}

	/**
	 * Check if this test failed (not passed, but not skipped or errored)
	 */
	public function isFailure():Bool {
		return outcome == TestOutcome.Failed;
	}

	/**
	 * Check if this test was skipped
	 */
	public function isSkipped():Bool {
		return outcome == TestOutcome.Skipped;
	}

	/**
	 * Check if this test encountered an error
	 */
	public function isError():Bool {
		return outcome == TestOutcome.Error;
	}

	/**
	 * Get the primary failure message, if any
	 */
	public function getFailureMessage():Null<String> {
		for (evidenceItem in evidence) {
			switch (evidenceItem) {
				case Failure(message, _):
					return message;
				case Error(error):
					return Std.string(error);
				case _:
					continue;
			}
		}
		return null;
	}

	/**
	 * Add additional evidence to this result (returns new instance)
	 */
	public function withEvidence(newEvidence:TestEvidence):TestResult {
		var updatedEvidence = evidence.copy();
		updatedEvidence.push(newEvidence);
		return new TestResult(testId, outcome, duration, executionContext, updatedEvidence);
	}
}

/**
 * Unique identifier for a test within the framework
 */
class TestId {
	public final suiteName:String;
	public final methodName:String;
	public final fullName:String;

	public function new(suiteName:String, methodName:String) {
		this.suiteName = suiteName;
		this.methodName = methodName;
		this.fullName = '${suiteName}.${methodName}';
	}

	public function toString():String {
		return fullName;
	}

	public function equals(other:TestId):Bool {
		return fullName == other.fullName;
	}
}

/**
 * Possible outcomes for test execution
 */
enum TestOutcome {
	Passed;
	Failed;
	Skipped;
	Error;
	Timeout;
}

/**
 * Time duration value object
 */
class Duration {
	public final milliseconds:Float;

	public function new(milliseconds:Float) {
		if (milliseconds < 0) {
			throw new bfr.test.core.errors.DomainError("Duration cannot be negative", "duration", milliseconds);
		}
		this.milliseconds = milliseconds;
	}

	public static function zero():Duration {
		return new Duration(0);
	}

	public static function fromSeconds(seconds:Float):Duration {
		return new Duration(seconds * 1000);
	}

	public function toSeconds():Float {
		return milliseconds / 1000;
	}

	public function add(other:Duration):Duration {
		return new Duration(milliseconds + other.milliseconds);
	}

	public function isZero():Bool {
		return milliseconds == 0;
	}

	public function toString():String {
		if (milliseconds < 1000) {
			return '${Math.round(milliseconds)}ms';
		} else {
			return '${Math.round(milliseconds / 100) / 10}s';
		}
	}
}

/**
 * Execution context for a test run
 */
class ExecutionContext {
	public final platformName:String;
	public final threadId:Null<String>;
	public final processId:Null<String>;
	public final environmentVariables:Map<String, String>;

	public function new(platformName:String, ?threadId:String, ?processId:String, ?environmentVariables:Map<String, String>) {
		this.platformName = platformName;
		this.threadId = threadId;
		this.processId = processId;
		this.environmentVariables = environmentVariables != null ? environmentVariables : new Map();
	}

	public static function forPlatform(platformName:String):ExecutionContext {
		var processId = null;
		#if sys
		processId = Std.string(Sys.getEnv("PID"));
		#end

		return new ExecutionContext(platformName, null, processId);
	}
}

/**
 * Evidence collected during test execution (assertions, logs, etc.)
 */
enum TestEvidence {
	Assertion(expected:Dynamic, actual:Dynamic, operator:String, ?message:String);
	Failure(message:String, ?stackTrace:String);
	Error(error:Dynamic);
	Skip(reason:String);
	Log(level:LogLevel, message:String);
	Benchmark(operation:String, duration:Duration);
}

/**
 * Log levels for test evidence
 */
enum LogLevel {
	Debug;
	Info;
	Warning;
	Error;
}

/**
 * Extensions for TestEvidence enum
 */
class TestEvidenceTools {
	public static function assertion(expected:Dynamic, actual:Dynamic, operator:String, ?message:String):TestEvidence {
		return TestEvidence.Assertion(expected, actual, operator, message);
	}

	public static function failure(message:String, ?stackTrace:String):TestEvidence {
		return TestEvidence.Failure(message, stackTrace);
	}

	public static function error(error:Dynamic):TestEvidence {
		return TestEvidence.Error(error);
	}

	public static function skip(reason:String):TestEvidence {
		return TestEvidence.Skip(reason);
	}

	public static function log(level:LogLevel, message:String):TestEvidence {
		return TestEvidence.Log(level, message);
	}

	public static function benchmark(operation:String, duration:Duration):TestEvidence {
		return TestEvidence.Benchmark(operation, duration);
	}
}
