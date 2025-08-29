package bfr.test.execution;

import bfr.test.annotations.TestInfo;

/**
 * Handles reflection-based test method invocation
 */
class TestMethodInvoker {
	public function new() {}

	public function resolveMethod(testInstance:Dynamic, testInfo:TestInfo):Dynamic {
		return Reflect.field(testInstance, testInfo.methodName);
	}

	public function invokeMethod(testInstance:Dynamic, method:Dynamic):Dynamic {
		return Reflect.callMethod(testInstance, method, []);
	}
}
