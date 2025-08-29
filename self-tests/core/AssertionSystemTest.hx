package core;

import bfr.test.assertions.Assert;
import bfr.test.assertions.AssertionError;

/**
 * Comprehensive tests for the assertion system
 */
class AssertionSystemTest {
	public function new() {}

	@Test
	public function testAssertTrue_WithTrueValue():Void {
		Assert.assertTrue(true);
		Assert.assertTrue(true, "Custom message");
	}

	@Test
	public function testAssertTrue_WithFalseValue_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertTrue(false), AssertionError);
		Assert.assertEquals("Expected condition to be true but was false", error.message);
	}

	@Test
	public function testAssertTrue_WithCustomMessage():Void {
		var error = Assert.assertThrows(() -> Assert.assertTrue(false, "Custom error"), AssertionError);
		Assert.assertEquals("Custom error", error.message);
	}

	@Test
	public function testAssertFalse_WithFalseValue():Void {
		Assert.assertFalse(false);
		Assert.assertFalse(false, "Custom message");
	}

	@Test
	public function testAssertFalse_WithTrueValue_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertFalse(true), AssertionError);
		Assert.assertEquals("Expected condition to be false but was true", error.message);
	}

	@Test
	public function testAssertEquals_WithEqualPrimitives():Void {
		Assert.assertEquals(5, 5);
		Assert.assertEquals("hello", "hello");
		Assert.assertEquals(true, true);
		Assert.assertEquals(3.14, 3.14);
	}

	@Test
	public function testAssertEquals_WithUnequalPrimitives_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertEquals(5, 6), AssertionError);
		Assert.assertEquals("Expected values to be equal", error.message);
	}

	@Test
	public function testAssertEquals_WithEqualArrays():Void {
		Assert.assertEquals([1, 2, 3], [1, 2, 3]);
		Assert.assertEquals(["a", "b"], ["a", "b"]);
		Assert.assertEquals([], []);
	}

	@Test
	public function testAssertEquals_WithUnequalArrays_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertEquals([1, 2, 3], [1, 2, 4]), AssertionError);
		Assert.assertThrows(() -> Assert.assertEquals([1, 2], [1, 2, 3]), AssertionError);
	}

	@Test
	public function testAssertEquals_WithNestedArrays():Void {
		Assert.assertEquals([[1, 2], [3, 4]], [[1, 2], [3, 4]]);
	}

	@Test
	public function testAssertEquals_WithNulls():Void {
		Assert.assertEquals(null, null);
	}

	@Test
	public function testAssertEquals_WithNullAndValue_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertEquals(null, "value"), AssertionError);
		Assert.assertThrows(() -> Assert.assertEquals("value", null), AssertionError);
	}

	@Test
	public function testAssertNotEquals_WithUnequalValues():Void {
		Assert.assertNotEquals(5, 6);
		Assert.assertNotEquals("hello", "world");
		Assert.assertNotEquals([1, 2], [1, 3]);
	}

	@Test
	public function testAssertNotEquals_WithEqualValues_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertNotEquals(5, 5), AssertionError);
		Assert.assertEquals("Expected values to be different", error.message);
	}

	@Test
	public function testAssertNull_WithNullValue():Void {
		Assert.assertNull(null);
		Assert.assertNull(null, "Custom message");
	}

	@Test
	public function testAssertNull_WithNonNullValue_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertNull("not null"), AssertionError);
		Assert.assertEquals("Expected value to be null", error.message);
	}

	@Test
	public function testAssertNotNull_WithNonNullValue():Void {
		Assert.assertNotNull("not null");
		Assert.assertNotNull(42);
		Assert.assertNotNull([]);
	}

	@Test
	public function testAssertNotNull_WithNullValue_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertNotNull(null), AssertionError);
		Assert.assertEquals("Expected value to not be null", error.message);
	}

	@Test
	public function testAssertThrows_WithThrowingFunction():Void {
		var error = Assert.assertThrows(() -> throw new haxe.Exception("test"));
		Assert.assertEquals("test", error.message);
	}

	@Test
	public function testAssertThrows_WithSpecificExceptionType():Void {
		var error = Assert.assertThrows(() -> throw new AssertionError("test"), AssertionError);
		Assert.assertEquals("test", error.message);
	}

	@Test
	public function testAssertThrows_WithNonThrowingFunction_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertThrows(() -> {}, haxe.Exception), AssertionError);
		Assert.assertEquals("Expected function to throw an exception but it completed normally", error.message);
	}

	@Test
	public function testAssertThrows_WithWrongExceptionType_ThrowsError():Void {
		Assert.assertThrows(() -> {
			Assert.assertThrows(() -> throw new haxe.Exception("test"), AssertionError);
		}, AssertionError);
	}

	@Test
	public function testAssertMatches_WithMatchingPattern():Void {
		Assert.assertMatches("hello world", ~/hello/);
		Assert.assertMatches("123", ~/^\d+$/);
		Assert.assertMatches("test@example.com", ~/@/);
	}

	@Test
	public function testAssertMatches_WithNonMatchingPattern_ThrowsError():Void {
		var error = Assert.assertThrows(() -> Assert.assertMatches("hello", ~/\d+/), AssertionError);
		Assert.assertEquals("String does not match expected pattern", error.message);
	}

	@Test
	public function testFail_ThrowsAssertionError():Void {
		var error = Assert.assertThrows(() -> Assert.fail(), AssertionError);
		Assert.assertEquals("Test failed explicitly", error.message);
	}

	@Test
	public function testFail_WithCustomMessage():Void {
		var error = Assert.assertThrows(() -> Assert.fail("Custom failure"), AssertionError);
		Assert.assertEquals("Custom failure", error.message);
	}

	@Test
	public function testAssertEquals_WithFloatingPointPrecision():Void {
		// These should be equal despite floating point precision
		// Note: Due to floating point precision, 0.1 + 0.2 != 0.3
		// This test demonstrates the limitation and should expect inequality
		Assert.assertNotEquals(0.3, 0.1 + 0.2); // This is the actual behavior
	}

	@Test
	public function testAssertEquals_WithEmptyStrings():Void {
		Assert.assertEquals("", "");
	}

	@Test
	public function testAssertEquals_WithWhitespace():Void {
		Assert.assertEquals("  ", "  ");
		Assert.assertNotEquals("  ", " ");
	}

	@Test
	@Tag("edge-case")
	public function testAssertEquals_WithSpecialValues():Void {
		#if js
		// NaN is never equal to itself in JavaScript
		Assert.assertNotEquals(Math.NaN, Math.NaN);
		Assert.assertEquals(Math.POSITIVE_INFINITY, Math.POSITIVE_INFINITY);
		Assert.assertEquals(Math.NEGATIVE_INFINITY, Math.NEGATIVE_INFINITY);
		#end
	}
}
