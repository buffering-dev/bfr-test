package bfr.test.assertions;

import bfr.test.errors.TestErrors.AssertionError;
import bfr.test.errors.TestErrors;
import bfr.test.matchers.*;

/**
 * Main assertion API for bfr.test framework.
 * Provides comprehensive assertion methods with clear error messages
 * and detailed context for debugging test failures.
 */
class Assert {
	/**
	 * Assert that a condition is true
	 */
	public static function isTrue(condition:Bool, ?message:String):Void {
		if (!condition) {
			var defaultMessage = "Expected condition to be true but was false";
			throw TestErrors.assertion(message != null ? message : defaultMessage, true, false, "isTrue");
		}
	}

	/**
	 * Assert that a condition is false
	 */
	public static function isFalse(condition:Bool, ?message:String):Void {
		if (condition) {
			var defaultMessage = "Expected condition to be false but was true";
			throw TestErrors.assertion(message != null ? message : defaultMessage, false, true, "isFalse");
		}
	}

	/**
	 * Assert that two values are equal
	 */
	public static function equals<T>(expected:T, actual:T, ?message:String):Void {
		if (!isEqual(expected, actual)) {
			var defaultMessage = "Expected values to be equal";
			throw TestErrors.assertion(message != null ? message : defaultMessage, expected, actual, "equals");
		}
	}

	/**
	 * Assert that two values are not equal
	 */
	public static function notEquals<T>(unexpected:T, actual:T, ?message:String):Void {
		if (isEqual(unexpected, actual)) {
			var defaultMessage = "Expected values to be different";
			throw TestErrors.assertion(message != null ? message : defaultMessage, 'not ${unexpected}', actual, "notEquals");
		}
	}

	/**
	 * Assert that a value is null
	 */
	public static function isNull(value:Dynamic, ?message:String):Void {
		if (value != null) {
			var defaultMessage = "Expected value to be null";
			throw TestErrors.assertion(message != null ? message : defaultMessage, null, value, "isNull");
		}
	}

	/**
	 * Assert that a value is not null
	 */
	public static function isNotNull(value:Dynamic, ?message:String):Void {
		if (value == null) {
			var defaultMessage = "Expected value to not be null";
			throw TestErrors.assertion(message != null ? message : defaultMessage, "not null", null, "isNotNull");
		}
	}

	/**
	 * Immediately fail the test with a message
	 */
	public static function fail(?message:String):Void {
		var defaultMessage = "Test failed explicitly";
		throw TestErrors.assertion(message != null ? message : defaultMessage, "test to pass", "explicit failure", "fail");
	}

	/**
	 * Assert that a function throws an exception
	 */
	public static function assertThrows<T:haxe.Exception>(fn:Void->Void, ?expectedType:Class<T>, ?message:String):T {
		try {
			fn();
			var defaultMessage = "Expected function to throw an exception but it completed normally";
			throw TestErrors.assertion(message != null ? message : defaultMessage, "exception", "no exception", "assertThrows");
		} catch (e:haxe.Exception) {
			if (expectedType != null && !Std.isOfType(e, expectedType)) {
				var defaultMessage = "Expected exception of specific type but got different type";
				throw TestErrors.assertion(message != null ? message : defaultMessage, Type.getClassName(expectedType), Type.getClassName(Type.getClass(e)),
					"assertThrows");
			}
			return cast e;
		}
	}

	/**
	 * Assert that a string matches a regular expression
	 */
	public static function assertMatches(value:String, pattern:EReg, ?message:String):Void {
		if (!pattern.match(value)) {
			var defaultMessage = 'String does not match expected pattern';
			throw TestErrors.assertion(message != null ? message : defaultMessage, "pattern match", value, "matches");
		}
	}

	/**
	 * Assert that a value matches a custom matcher
	 */
	public static function assertThat<T>(value:T, matcher:Matcher<T>, ?message:String):Void {
		if (!matcher.matches(value)) {
			var defaultMessage = matcher.describe();
			throw TestErrors.assertion(message != null ? message : defaultMessage, matcher.expected(), value, "assertThat");
		}
	}

	// Legacy method names for backward compatibility
	public static function assertTrue(condition:Bool, ?message:String):Void {
		isTrue(condition, message);
	}

	public static function assertFalse(condition:Bool, ?message:String):Void {
		isFalse(condition, message);
	}

	public static function assertEquals<T>(expected:T, actual:T, ?message:String):Void {
		equals(expected, actual, message);
	}

	public static function assertNotEquals<T>(unexpected:T, actual:T, ?message:String):Void {
		notEquals(unexpected, actual, message);
	}

	public static function assertNull<T>(value:T, ?message:String):Void {
		isNull(value, message);
	}

	public static function assertNotNull<T>(value:T, ?message:String):Void {
		isNotNull(value, message);
	}

	/**
	 * Enhanced helper function to compare values for equality.
	 * Handles deep comparison of complex data structures.
	 */
	static function isEqual<T>(a:T, b:T):Bool {
		// Handle null cases
		if (a == null && b == null)
			return true;
		if (a == null || b == null)
			return false;

		// Handle primitive types
		if (isPrimitive(a) && isPrimitive(b)) {
			return a == b;
		}

		// Handle arrays with deep comparison
		if (Std.isOfType(a, Array) && Std.isOfType(b, Array)) {
			return compareArrays(cast a, cast b);
		}

		// Handle objects with property comparison
		if (Reflect.isObject(a) && Reflect.isObject(b)) {
			return compareObjects(a, b);
		}

		// Default comparison for other types
		return a == b;
	}

	static function isPrimitive(value:Dynamic):Bool {
		return Std.isOfType(value, String) || Std.isOfType(value, Int) || Std.isOfType(value, Float) || Std.isOfType(value, Bool);
	}

	static function compareArrays<T>(a:Array<T>, b:Array<T>):Bool {
		if (a.length != b.length)
			return false;

		for (i in 0...a.length) {
			if (!isEqual(a[i], b[i]))
				return false;
		}

		return true;
	}

	static function compareObjects(a:Dynamic, b:Dynamic):Bool {
		var aFields = Reflect.fields(a);
		var bFields = Reflect.fields(b);

		// Quick length check
		if (aFields.length != bFields.length)
			return false;

		// Compare all fields
		for (field in aFields) {
			if (!Reflect.hasField(b, field))
				return false;

			var aValue = Reflect.field(a, field);
			var bValue = Reflect.field(b, field);

			if (!isEqual(aValue, bValue))
				return false;
		}

		return true;
	}
}
