package bfr.test.infrastructure.execution;

import bfr.async.Promise;
import bfr.test.application.ports.Ports;
import bfr.test.core.domain.TestConfiguration;

/**
 * Test execution adapter - placeholder implementation.
 * Would integrate with existing TestExecutor functionality.
 */
class TestExecutionAdapter implements ITestExecutionPort {
	final platformPort:IPlatformPort;

	public function new(platformPort:IPlatformPort) {
		this.platformPort = platformPort;
	}

	public function executeTest(testSpec:TestSpecification, config:TestConfiguration):Promise<bfr.test.core.domain.TestResult> {
		// This would integrate with existing test execution logic
		var testId = testSpec.id;
		var duration = new bfr.test.core.domain.TestResult.Duration(100);
		var context = bfr.test.core.domain.TestResult.ExecutionContext.forPlatform(platformPort.getPlatformInfo().name);

		return Promise.resolve(bfr.test.core.domain.TestResult.passed(testId, duration, context));
	}

	public function executeTests(testSpecs:Array<TestSpecification>, config:TestConfiguration):Promise<Array<bfr.test.core.domain.TestResult>> {
		var promises = testSpecs.map(spec -> executeTest(spec, config));
		return Promise.all(promises);
	}

	public function cancelExecution(reason:String):Promise<Bool> {
		return Promise.resolve(true);
	}

	public function isExecuting():Bool {
		return false;
	}
}
