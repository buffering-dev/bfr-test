package bfr.test.results;

import bfr.test.TestCoverage;
import bfr.test.TestResult;
import bfr.test.TestStatus;
import bfr.test.annotations.TestInfo;
import bfr.test.infrastructure.TestCoverageCollector;

/**
 * Builds TestResult objects with timing and coverage data
 */
class TestResultBuilder {
	final platformName:String;
	final coverageCollector:TestCoverageCollector;

	public function new(platformName:String, coverageCollector:TestCoverageCollector) {
		this.platformName = platformName;
		this.coverageCollector = coverageCollector;
	}

	public function createResult(testInfo:TestInfo, status:TestStatus, startTime:Float, ?message:String, ?stackTrace:String):TestResult {
		final endTime = haxe.Timer.stamp() * 1000;
		final duration = endTime - startTime;
		final coverage = coverageCollector.collectCoverage();

		return new TestResult(testInfo.getFullName(), status, duration, platformName, testInfo.tags, message, stackTrace, coverage, startTime, endTime);
	}

	public function createTimeoutResult(testInfo:TestInfo, startTime:Float, timeoutMs:Float):TestResult {
		return createResult(testInfo, TestStatus.Timeout, startTime, 'Test timed out after ${timeoutMs}ms');
	}

	public function createErrorResult(testInfo:TestInfo, startTime:Float, message:String, ?stackTrace:String):TestResult {
		return createResult(testInfo, TestStatus.Error, startTime, message, stackTrace);
	}

	public function createFailureResult(testInfo:TestInfo, startTime:Float, message:String, ?stackTrace:String):TestResult {
		return createResult(testInfo, TestStatus.Failed, startTime, message, stackTrace);
	}

	public function createPassedResult(testInfo:TestInfo, startTime:Float):TestResult {
		return createResult(testInfo, TestStatus.Passed, startTime);
	}

	public function createSkippedResult(testInfo:TestInfo, startTime:Float, reason:String):TestResult {
		return createResult(testInfo, TestStatus.Skipped, startTime, reason);
	}
}
