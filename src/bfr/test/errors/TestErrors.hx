package bfr.test.errors;

/**
 * Base class for all bfr-test related errors.
 * Provides consistent error structure and context.
 */
class TestFrameworkError {
	public final message:String;
	public final context:Map<String, Dynamic>;
	public final cause:Dynamic;
	public final timestamp:Float;

	public function new(message:String, ?context:Map<String, Dynamic>, ?cause:Dynamic) {
		this.message = message;
		this.context = context != null ? context : new Map<String, Dynamic>();
		this.cause = cause;
		this.timestamp = haxe.Timer.stamp() * 1000;
	}

	public function toString():String {
		var result = 'TestFrameworkError: ${message}';

		if (context.keys().hasNext()) {
			result += '\nContext:';
			for (key in context.keys()) {
				result += '\n  ${key}: ${context.get(key)}';
			}
		}

		if (cause != null) {
			result += '\nCaused by: ${cause}';
		}

		return result;
	}

	/**
	 * Add context information to this error
	 */
	public function addContext(key:String, value:Dynamic):TestFrameworkError {
		context.set(key, value);
		return this;
	}

	/**
	 * Get context value by key
	 */
	public function getContext(key:String):Dynamic {
		return context.get(key);
	}
}

/**
 * Error thrown when a test assertion fails
 */
class AssertionError extends haxe.Exception {
	public final expected:Dynamic;
	public final actual:Dynamic;
	public final operatorName:String;
	public final context:Map<String, Dynamic>;
	public final timestamp:Float;

	public function new(message:String, ?expected:Dynamic, ?actual:Dynamic, ?operatorName:String) {
		super(message);
		this.expected = expected;
		this.actual = actual;
		this.operatorName = operatorName != null ? operatorName : "equals";
		this.context = new Map<String, Dynamic>();
		this.timestamp = haxe.Timer.stamp() * 1000;

		if (expected != null)
			addContext("expected", expected);
		if (actual != null)
			addContext("actual", actual);
		addContext("operator", this.operatorName);
	}

	/**
	 * Add context information to this error
	 */
	public function addContext(key:String, value:Dynamic):AssertionError {
		context.set(key, value);
		return this;
	}

	/**
	 * Get context value by key
	 */
	public function getContext(key:String):Dynamic {
		return context.get(key);
	}

	override public function toString():String {
		var result = 'AssertionError: ${message}';
		if (expected != null || actual != null) {
			result += '\n  Expected: ${expected}';
			result += '\n  Actual: ${actual}';
			result += '\n  Operator: ${operatorName}';
		}

		if (context.keys().hasNext()) {
			var hasAdditionalContext = false;
			for (key in context.keys()) {
				if (key != "expected" && key != "actual" && key != "operator") {
					if (!hasAdditionalContext) {
						result += '\nAdditional Context:';
						hasAdditionalContext = true;
					}
					result += '\n  ${key}: ${context.get(key)}';
				}
			}
		}

		return result;
	}
}

/**
 * Error thrown when a test times out
 */
class TestTimeoutError extends TestFrameworkError {
	public final timeoutMs:Float;
	public final actualMs:Float;

	public function new(testName:String, timeoutMs:Float, actualMs:Float) {
		super('Test "${testName}" timed out after ${timeoutMs}ms (ran for ${actualMs}ms)');
		this.timeoutMs = timeoutMs;
		this.actualMs = actualMs;

		addContext("testName", testName);
		addContext("timeoutMs", timeoutMs);
		addContext("actualMs", actualMs);
	}
}

/**
 * Error thrown when test setup or configuration is invalid
 */
class TestConfigurationError extends TestFrameworkError {
	public final configurationKey:String;
	public final configurationValue:Dynamic;

	public function new(message:String, configurationKey:String, configurationValue:Dynamic) {
		super(message);
		this.configurationKey = configurationKey;
		this.configurationValue = configurationValue;

		addContext("configurationKey", configurationKey);
		addContext("configurationValue", configurationValue);
	}
}

/**
 * Error thrown when a test dependency fails
 */
class TestDependencyError extends TestFrameworkError {
	public final dependentTest:String;
	public final failedDependency:String;

	public function new(dependentTest:String, failedDependency:String) {
		super('Test "${dependentTest}" skipped because dependency "${failedDependency}" failed');
		this.dependentTest = dependentTest;
		this.failedDependency = failedDependency;

		addContext("dependentTest", dependentTest);
		addContext("failedDependency", failedDependency);
	}
}

/**
 * Error thrown when test discovery fails
 */
class TestDiscoveryError extends TestFrameworkError {
	public final className:String;
	public final methodName:String;

	public function new(message:String, className:String, ?methodName:String) {
		super(message);
		this.className = className;
		this.methodName = methodName;

		addContext("className", className);
		if (methodName != null) {
			addContext("methodName", methodName);
		}
	}
}

/**
 * Error thrown when a platform-specific operation fails
 */
class PlatformError extends TestFrameworkError {
	public final platformName:String;
	public final operation:String;

	public function new(message:String, platformName:String, operation:String) {
		super(message);
		this.platformName = platformName;
		this.operation = operation;

		addContext("platformName", platformName);
		addContext("operation", operation);
	}
}

/**
 * Utility class for creating common test errors with context
 */
class TestErrors {
	/**
	 * Create an assertion error with detailed context
	 */
	public static function assertion(message:String, expected:Dynamic, actual:Dynamic, ?operatorName:String, ?testName:String, ?fileName:String,
			?lineNumber:Int):AssertionError {
		var error = new AssertionError(message, expected, actual, operatorName);

		if (testName != null)
			error.addContext("testName", testName);
		if (fileName != null)
			error.addContext("fileName", fileName);
		if (lineNumber != null)
			error.addContext("lineNumber", lineNumber);

		return error;
	}

	/**
	 * Create a timeout error with execution context
	 */
	public static function timeout(testName:String, timeoutMs:Float, actualMs:Float, ?operation:String):TestTimeoutError {
		var error = new TestTimeoutError(testName, timeoutMs, actualMs);
		if (operation != null)
			error.addContext("operation", operation);
		return error;
	}

	/**
	 * Create a configuration error with validation details
	 */
	public static function configuration(message:String, key:String, value:Dynamic, ?validValues:Array<Dynamic>):TestConfigurationError {
		var error = new TestConfigurationError(message, key, value);
		if (validValues != null)
			error.addContext("validValues", validValues);
		return error;
	}

	/**
	 * Create a platform error with system context
	 */
	public static function platform(message:String, platformName:String, operation:String, ?systemInfo:Map<String, Dynamic>):PlatformError {
		var error = new PlatformError(message, platformName, operation);
		if (systemInfo != null) {
			for (key in systemInfo.keys()) {
				error.addContext(key, systemInfo.get(key));
			}
		}
		return error;
	}
}
