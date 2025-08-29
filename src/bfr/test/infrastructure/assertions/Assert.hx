package bfr.test.infrastructure.assertions;

import bfr.test.core.errors.DomainErrors;

/**
 * Improved assertion system with better error messages and type safety.
 * Integrates with the new error system.
 */
class Assert {
	/**
	 * Assert that a condition is true
	 */
	public static function isTrue(condition:Bool, ?message:String):Void {
		if (!condition) {
			throw FrameworkError.assertionFailure(true, false, "isTrue", message);
		}
	}

	/**
	 * Assert that a condition is false
	 */
	public static function isFalse(condition:Bool, ?message:String):Void {
		if (condition) {
			throw FrameworkError.assertionFailure(false, true, "isFalse", message);
		}
	}

	/**
	 * Assert that two values are equal
	 */
	public static function equals<T>(expected:T, actual:T, ?message:String):Void {
		if (!areEqual(expected, actual)) {
			throw FrameworkError.assertionFailure(expected, actual, "equals", message);
		}
	}

	/**
	 * Assert that two values are not equal
	 */
	public static function notEquals<T>(expected:T, actual:T, ?message:String):Void {
		if (areEqual(expected, actual)) {
			throw FrameworkError.assertionFailure(expected, actual, "notEquals", message);
		}
	}

	/**
	 * Assert that a value is null
	 */
	public static function isNull(value:Dynamic, ?message:String):Void {
		if (value != null) {
			throw FrameworkError.assertionFailure(null, value, "isNull", message);
		}
	}

	/**
	 * Assert that a value is not null
	 */
	public static function isNotNull(value:Dynamic, ?message:String):Void {
		if (value == null) {
			throw FrameworkError.assertionFailure("not null", null, "isNotNull", message);
		}
	}

	/**
	 * Assert that a value is of a specific type
	 */
	public static function isType<T>(value:Dynamic, expectedType:Class<T>, ?message:String):Void {
		if (!Std.isOfType(value, expectedType)) {
			var actualType = Type.getClass(value);
			var actualTypeName = actualType != null ? Type.getClassName(actualType) : "unknown";
			var expectedTypeName = Type.getClassName(expectedType);
			throw FrameworkError.assertionFailure(expectedTypeName, actualTypeName, "isType", message);
		}
	}

	/**
	 * Assert that a string contains a substring
	 */
	public static function contains(haystack:String, needle:String, ?message:String):Void {
		if (haystack.indexOf(needle) == -1) {
			throw FrameworkError.assertionFailure('string containing "${needle}"', haystack, "contains", message);
		}
	}

	/**
	 * Assert that a string matches a regular expression
	 */
	public static function matches(value:String, pattern:EReg, ?message:String):Void {
		if (!pattern.match(value)) {
			throw FrameworkError.assertionFailure('string matching ${pattern}', value, "matches", message);
		}
	}

	/**
	 * Assert that an array contains a specific element
	 */
	public static function arrayContains<T>(array:Array<T>, element:T, ?message:String):Void {
		if (array.indexOf(element) == -1) {
			throw FrameworkError.assertionFailure('array containing ${element}', array, "arrayContains", message);
		}
	}

	/**
	 * Assert that an array has a specific length
	 */
	public static function arrayLength<T>(array:Array<T>, expectedLength:Int, ?message:String):Void {
		if (array.length != expectedLength) {
			throw FrameworkError.assertionFailure(expectedLength, array.length, "arrayLength", message);
		}
	}

	/**
	 * Assert that a function throws an exception
	 */
	public static function throws(func:Void->Void, ?expectedType:Class<Dynamic>, ?message:String):Void {
		var thrown = false;
		var actualException:Dynamic = null;

		try {
			func();
		} catch (e:Dynamic) {
			thrown = true;
			actualException = e;

			if (expectedType != null && !Std.isOfType(e, expectedType)) {
				var actualType = Type.getClass(e);
				var actualTypeName = actualType != null ? Type.getClassName(actualType) : "unknown";
				var expectedTypeName = Type.getClassName(expectedType);
				throw FrameworkError.assertionFailure(expectedTypeName, actualTypeName, "throws", message);
			}
		}

		if (!thrown) {
			var expectedMessage = expectedType != null ? Type.getClassName(expectedType) : "any exception";
			throw FrameworkError.assertionFailure(expectedMessage, "no exception", "throws", message);
		}
	}

	/**
	 * Assert that two floating point numbers are approximately equal
	 */
	public static function floatEquals(expected:Float, actual:Float, tolerance:Float = 0.0001, ?message:String):Void {
		var diff = Math.abs(expected - actual);
		if (diff > tolerance) {
			var customMessage = message != null ? message : 'Expected ${actual} to be within ${tolerance} of ${expected}';
			throw FrameworkError.assertionFailure(expected, actual, "floatEquals", customMessage);
		}
	}

	/**
	 * Immediately fail the test with a message
	 */
	public static function fail(?message:String):Void {
		var failMessage = message != null ? message : "Test failed";
		throw FrameworkError.assertionFailure("success", "failure", "fail", failMessage);
	}

	/**
	 * Compare two values for equality, handling special cases
	 */
	private static function areEqual<T>(a:T, b:T):Bool {
		// Handle null cases
		if (a == null && b == null)
			return true;
		if (a == null || b == null)
			return false;

		// Use Haxe's built-in equality for most cases
		return a == b;
	}
}
