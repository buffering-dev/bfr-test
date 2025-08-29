package bfr.test.core.errors;

/**
 * Base class for all domain-related errors in the test framework.
 * Domain errors represent business rule violations or invalid states.
 */
class DomainError extends haxe.Exception {
	public final context:ErrorContext;
	public final correlationId:String;
	public final timestamp:Float;
	public final errorCode:String;

	public function new(message:String, ?property:String, ?value:Dynamic, ?validValues:Array<Dynamic>, ?cause:Dynamic) {
		super(message, cause);

		this.correlationId = generateCorrelationId();
		this.timestamp = haxe.Timer.stamp() * 1000;
		this.errorCode = generateErrorCode();
		this.context = new ErrorContext(property, value, validValues);
	}

	/**
	 * Create a domain error for invalid configuration
	 */
	public static function invalidConfiguration(property:String, value:Dynamic, ?validValues:Array<Dynamic>):DomainError {
		var message = 'Invalid configuration for property "${property}": ${value}';
		if (validValues != null && validValues.length > 0) {
			message += '. Valid values: ${validValues.join(", ")}';
		}
		return new DomainError(message, property, value, validValues);
	}

	/**
	 * Create a domain error for invalid test state
	 */
	public static function invalidTestState(testName:String, currentState:String, expectedState:String):DomainError {
		var message = 'Test "${testName}" is in invalid state "${currentState}", expected "${expectedState}"';
		return new DomainError(message, "testState", currentState, [expectedState]);
	}

	/**
	 * Create a domain error for dependency violations
	 */
	public static function dependencyViolation(dependentTest:String, failedDependency:String):DomainError {
		var message = 'Test "${dependentTest}" cannot run because dependency "${failedDependency}" failed';
		return new DomainError(message, "dependency", failedDependency);
	}

	/**
	 * Add contextual information to this error
	 */
	public function withContext(key:String, value:Dynamic):DomainError {
		context.add(key, value);
		return this;
	}

	/**
	 * Get recovery suggestions for this error
	 */
	public function getRecoverySuggestions():Array<String> {
		var suggestions:Array<String> = [];

		if (context.property != null && context.validValues != null && context.validValues.length > 0) {
			suggestions.push('Try using one of: ${context.validValues.join(", ")}');
		}

		if (context.property == "timeout" && context.value != null) {
			suggestions.push('Increase timeout value or check for infinite loops');
		}

		if (context.property == "dependency") {
			suggestions.push('Fix the failing dependency test first');
			suggestions.push('Remove the dependency annotation if not needed');
		}

		return suggestions;
	}

	private function generateErrorCode():String {
		return 'DOM_${Math.floor(Math.random() * 9000) + 1000}';
	}

	private function generateCorrelationId():String {
		var chars = "0123456789abcdef";
		var result = "";
		for (i in 0...8) {
			result += chars.charAt(Math.floor(Math.random() * chars.length));
		}
		return result;
	}

	override public function toString():String {
		var result = 'DomainError [${errorCode}:${correlationId}]: ${message}';

		if (context.hasData()) {
			result += '\nContext: ${context.toString()}';
		}

		var suggestions = getRecoverySuggestions();
		if (suggestions.length > 0) {
			result += '\nSuggestions:';
			for (suggestion in suggestions) {
				result += '\n  - ${suggestion}';
			}
		}

		if (previous != null) {
			result += '\nCaused by: ${previous}';
		}

		return result;
	}
}

/**
 * Infrastructure errors for I/O and platform-specific operations
 */
class InfrastructureError extends haxe.Exception {
	public final operation:String;
	public final platformName:String;
	public final retryable:Bool;
	public final context:ErrorContext;
	public final correlationId:String;
	public final timestamp:Float;

	public function new(message:String, operation:String, platformName:String, retryable:Bool = false, ?cause:Dynamic) {
		super(message, cause);

		this.operation = operation;
		this.platformName = platformName;
		this.retryable = retryable;
		this.correlationId = generateCorrelationId();
		this.timestamp = haxe.Timer.stamp() * 1000;
		this.context = new ErrorContext();
	}

	/**
	 * Create an infrastructure error for file operations
	 */
	public static function fileOperation(operation:String, filePath:String, platformName:String, ?cause:Dynamic):InfrastructureError {
		var message = 'File ${operation} failed for "${filePath}" on ${platformName}';
		var error = new InfrastructureError(message, operation, platformName, false, cause);
		error.context.add("filePath", filePath);
		return error;
	}

	/**
	 * Create an infrastructure error for network operations
	 */
	public static function networkOperation(operation:String, endpoint:String, platformName:String, ?cause:Dynamic):InfrastructureError {
		var message = 'Network ${operation} failed for "${endpoint}" on ${platformName}';
		var error = new InfrastructureError(message, operation, platformName, true, cause);
		error.context.add("endpoint", endpoint);
		return error;
	}

	/**
	 * Create an infrastructure error for platform-specific operations
	 */
	public static function platformOperation(operation:String, platformName:String, ?details:String, ?cause:Dynamic):InfrastructureError {
		var message = 'Platform operation "${operation}" failed on ${platformName}';
		if (details != null) {
			message += ': ${details}';
		}
		return new InfrastructureError(message, operation, platformName, false, cause);
	}

	public function getRecoverySuggestions():Array<String> {
		var suggestions:Array<String> = [];

		if (retryable) {
			suggestions.push('Retry the operation after a brief delay');
		}

		if (operation.indexOf("file") >= 0) {
			suggestions.push('Check file permissions and disk space');
			suggestions.push('Verify the file path exists');
		}

		if (operation.indexOf("network") >= 0) {
			suggestions.push('Check network connectivity');
			suggestions.push('Verify the endpoint is accessible');
		}

		return suggestions;
	}

	private function generateCorrelationId():String {
		var chars = "0123456789abcdef";
		var result = "";
		for (i in 0...8) {
			result += chars.charAt(Math.floor(Math.random() * chars.length));
		}
		return result;
	}

	override public function toString():String {
		var result = 'InfrastructureError [${correlationId}]: ${message}';
		result += '\nOperation: ${operation}';
		result += '\nPlatform: ${platformName}';
		result += '\nRetryable: ${retryable}';

		if (context.hasData()) {
			result += '\nContext: ${context.toString()}';
		}

		var suggestions = getRecoverySuggestions();
		if (suggestions.length > 0) {
			result += '\nSuggestions:';
			for (suggestion in suggestions) {
				result += '\n  - ${suggestion}';
			}
		}

		if (previous != null) {
			result += '\nCaused by: ${previous}';
		}

		return result;
	}
}

/**
 * Framework errors for internal test framework issues
 */
class FrameworkError extends haxe.Exception {
	public final component:String;
	public final version:String;
	public final context:ErrorContext;
	public final correlationId:String;
	public final timestamp:Float;

	public function new(message:String, component:String, ?cause:Dynamic) {
		super(message, cause);

		this.component = component;
		this.version = getFrameworkVersion();
		this.correlationId = generateCorrelationId();
		this.timestamp = haxe.Timer.stamp() * 1000;
		this.context = new ErrorContext();
	}

	/**
	 * Create a framework error for assertion failures
	 */
	public static function assertionFailure(expected:Dynamic, actual:Dynamic, operator:String, ?customMessage:String):FrameworkError {
		var message = customMessage != null ? customMessage : 'Assertion failed';
		var error = new FrameworkError(message, "assertions");
		error.context.add("expected", expected);
		error.context.add("actual", actual);
		error.context.add("operator", operator);
		return error;
	}

	/**
	 * Create a framework error for internal bugs
	 */
	public static function internalError(component:String, details:String, ?cause:Dynamic):FrameworkError {
		var message = 'Internal framework error in ${component}: ${details}';
		return new FrameworkError(message, component, cause);
	}

	public function getRecoverySuggestions():Array<String> {
		var suggestions:Array<String> = [];

		if (component == "assertions") {
			suggestions.push('Check that expected and actual values are of compatible types');
			suggestions.push('Review the assertion message for details');
		}

		suggestions.push('Report this issue to the bfr-test maintainers');
		suggestions.push('Include the full error message and correlation ID');

		return suggestions;
	}

	private function getFrameworkVersion():String {
		// This would normally come from a build-time constant or package.json
		return "1.0.0-dev";
	}

	private function generateCorrelationId():String {
		var chars = "0123456789abcdef";
		var result = "";
		for (i in 0...8) {
			result += chars.charAt(Math.floor(Math.random() * chars.length));
		}
		return result;
	}

	override public function toString():String {
		var result = 'FrameworkError [${correlationId}]: ${message}';
		result += '\nComponent: ${component}';
		result += '\nVersion: ${version}';

		if (context.hasData()) {
			result += '\nContext: ${context.toString()}';
		}

		var suggestions = getRecoverySuggestions();
		if (suggestions.length > 0) {
			result += '\nSuggestions:';
			for (suggestion in suggestions) {
				result += '\n  - ${suggestion}';
			}
		}

		if (previous != null) {
			result += '\nCaused by: ${previous}';
		}

		return result;
	}
}

/**
 * Structured context information for errors
 */
class ErrorContext {
	private final data:Map<String, Dynamic>;

	public final property:Null<String>;
	public final value:Dynamic;
	public final validValues:Null<Array<Dynamic>>;

	public function new(?property:String, ?value:Dynamic, ?validValues:Array<Dynamic>) {
		this.data = new Map<String, Dynamic>();
		this.property = property;
		this.value = value;
		this.validValues = validValues;

		if (property != null) {
			data.set("property", property);
		}
		if (value != null) {
			data.set("value", value);
		}
		if (validValues != null) {
			data.set("validValues", validValues);
		}
	}

	public function add(key:String, value:Dynamic):Void {
		data.set(key, value);
	}

	public function get(key:String):Dynamic {
		return data.get(key);
	}

	public function hasData():Bool {
		return data.keys().hasNext();
	}

	public function toString():String {
		var parts:Array<String> = [];
		for (key in data.keys()) {
			parts.push('${key}=${data.get(key)}');
		}
		return parts.join(", ");
	}
}
