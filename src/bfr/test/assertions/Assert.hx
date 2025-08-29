package bfr.test.assertions;

import bfr.test.assertions.AssertionError;
import bfr.test.matchers.*;

/**
 * Main assertion API for bfr.test framework
 */
class Assert {
	/**
	 * Asserts that a condition is true
	 */
	public static function assertTrue(condition:Bool, ?message:String):Void {
		if (!condition) {
			throw new AssertionError(message != null ? message : "Expected true but got false", true, false);
		}
	}

	/**
	 * Asserts that a condition is false
	 */
	public static function assertFalse(condition:Bool, ?message:String):Void {
		if (condition) {
			throw new AssertionError(message != null ? message : "Expected false but got true", false, true);
		}
	}

	/**
	 * Asserts that two values are equal
	 */
	public static function assertEquals<T>(expected:T, actual:T, ?message:String):Void {
		if (!isEqual(expected, actual)) {
			throw new AssertionError(message != null ? message : "Values are not equal", expected, actual, "==");
		}
	}

	/**
	 * Asserts that two values are not equal
	 */
	public static function assertNotEquals<T>(unexpected:T, actual:T, ?message:String):Void {
		if (isEqual(unexpected, actual)) {
			throw new AssertionError(message != null ? message : "Values should not be equal", "not " + unexpected, actual, "!=");
		}
	}

	/**
	 * Asserts that a value is null
	 */
	public static function assertNull<T>(value:T, ?message:String):Void {
		if (value != null) {
			throw new AssertionError(message != null ? message : "Expected null but got value", null, value);
		}
	}

	/**
	 * Asserts that a value is not null
	 */
	public static function assertNotNull<T>(value:T, ?message:String):Void {
		if (value == null) {
			throw new AssertionError(message != null ? message : "Expected non-null value but got null", "not null", null);
		}
	}

	/**
	 * Asserts that a function throws an exception
	 */
	public static function assertThrows<T:haxe.Exception>(fn:Void->Void, ?expectedType:Class<T>, ?message:String):T {
		try {
			fn();
			throw new AssertionError(message != null ? message : "Expected function to throw but it didn't", "exception", "no exception");
		} catch (e:haxe.Exception) {
			if (expectedType != null && !Std.isOfType(e, expectedType)) {
				throw new AssertionError(message != null ? message : "Wrong exception type thrown", expectedType, Type.getClass(e));
			}
			return cast e;
		}
	}

	/**
	 * Asserts that a string matches a regular expression
	 */
	public static function assertMatches(value:String, pattern:EReg, ?message:String):Void {
		if (!pattern.match(value)) {
			throw new AssertionError(message != null ? message : "String does not match pattern", "pattern match", value, "~=");
		}
	}

	/**
	 * Asserts that a value matches a custom matcher
	 */
	public static function assertThat<T>(value:T, matcher:Matcher<T>, ?message:String):Void {
		if (!matcher.matches(value)) {
			throw new AssertionError(message != null ? message : matcher.describe(), matcher.expected(), value);
		}
	}

	/**
	 * Unconditionally fails a test
	 */
	public static function fail(?message:String):Void {
		throw new AssertionError(message != null ? message : "Test failed");
	}

	/**
	 * Helper function to compare values for equality
	 */
	static function isEqual<T>(a:T, b:T):Bool {
		// Handle null cases
		if (a == null && b == null)
			return true;
		if (a == null || b == null)
			return false;

		// For arrays, compare element by element
		if (Std.isOfType(a, Array) && Std.isOfType(b, Array)) {
			var arrA:Array<Dynamic> = cast a;
			var arrB:Array<Dynamic> = cast b;
			if (arrA.length != arrB.length)
				return false;
			for (i in 0...arrA.length) {
				if (!isEqual(arrA[i], arrB[i]))
					return false;
			}
			return true;
		}

		// For objects, use Reflect.compare if available
		#if (js || neko || php || python)
		if (Reflect.isObject(a) && Reflect.isObject(b)) {
			return Reflect.compare(a, b) == 0;
		}
		#end

		// Default comparison
		return a == b;
	}
}
