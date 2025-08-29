package bfr.test.infrastructure.reporting;

import bfr.async.Promise;
import bfr.test.application.ports.Ports;

/**
 * Reporting adapter - placeholder implementation.
 * Would coordinate with existing reporter implementations.
 */
class ReportingAdapter implements IReportingPort {
	public function new() {}

	public function reportExecutionStart(config:bfr.test.core.domain.TestConfiguration, testCount:Int):Promise<Void> {
		return Promise.resolve(null);
	}

	public function reportTestCompletion(result:bfr.test.core.domain.TestResult):Promise<Void> {
		return Promise.resolve(null);
	}

	public function reportExecutionCompletion(results:Array<bfr.test.core.domain.TestResult>, summary:ExecutionSummary):Promise<Void> {
		return Promise.resolve(null);
	}

	public function reportIssue(issue:ExecutionIssue):Promise<Void> {
		return Promise.resolve(null);
	}
}
