package core;

import bfr.test.assertions.Assert;
import bfr.test.assertions.AssertionError;
import bfr.test.matchers.Matchers;

/**
 * Comprehensive tests for the matcher system
 */
class MatcherSystemTest {
	public function new() {}

	// String Matchers Tests

	@Test
	public function testStartsWith_WithMatchingString():Void {
		Assert.assertThat("hello world", Matchers.startsWith("hello"));
		Assert.assertThat("test", Matchers.startsWith(""));
		Assert.assertThat("single", Matchers.startsWith("single"));
	}

	@Test
	public function testStartsWith_WithNonMatchingString_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("hello world", Matchers.startsWith("world")), AssertionError);
	}

	@Test
	public function testStartsWith_WithNullString_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat(null, Matchers.startsWith("hello")), AssertionError);
	}

	@Test
	public function testEndsWith_WithMatchingString():Void {
		Assert.assertThat("hello world", Matchers.endsWith("world"));
		Assert.assertThat("test", Matchers.endsWith(""));
		Assert.assertThat("single", Matchers.endsWith("single"));
	}

	@Test
	public function testEndsWith_WithNonMatchingString_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("hello world", Matchers.endsWith("hello")), AssertionError);
	}

	@Test
	public function testContains_WithMatchingSubstring():Void {
		Assert.assertThat("hello world", Matchers.contains("lo wo"));
		Assert.assertThat("test", Matchers.contains("es"));
		Assert.assertThat("single", Matchers.contains(""));
	}

	@Test
	public function testContains_WithNonMatchingSubstring_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("hello", Matchers.contains("xyz")), AssertionError);
	}

	@Test
	public function testMatchesRegex_WithMatchingPattern():Void {
		Assert.assertThat("hello123", Matchers.matchesRegex(~/\w+\d+/));
		Assert.assertThat("test@example.com", Matchers.matchesRegex(~/\w+@\w+\.\w+/));
	}

	@Test
	public function testMatchesRegex_WithNonMatchingPattern_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("hello", Matchers.matchesRegex(~/^\d+$/)), AssertionError);
	}

	// Array Matchers Tests

	@Test
	public function testContainsItem_WithExistingItem():Void {
		Assert.assertThat([1, 2, 3], Matchers.containsItem(2));
		Assert.assertThat(["a", "b", "c"], Matchers.containsItem("b"));
	}

	@Test
	public function testContainsItem_WithNonExistingItem_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat([1, 2, 3], Matchers.containsItem(4)), AssertionError);
	}

	@Test
	public function testContainsItem_WithEmptyArray_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat([], Matchers.containsItem(1)), AssertionError);
	}

	@Test
	public function testContainsItem_WithNullArray_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat(null, Matchers.containsItem(1)), AssertionError);
	}

	// Null Matchers Tests

	@Test
	public function testIsNull_WithNullValue():Void {
		Assert.assertThat(null, Matchers.isNull());
	}

	@Test
	public function testIsNull_WithNonNullValue_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("not null", Matchers.isNull()), AssertionError);
		Assert.assertThrows(() -> Assert.assertThat(0, Matchers.isNull()), AssertionError);
	}

	@Test
	public function testIsNotNull_WithNonNullValue():Void {
		Assert.assertThat("not null", Matchers.isNotNull());
		Assert.assertThat(42, Matchers.isNotNull());
		Assert.assertThat([], Matchers.isNotNull());
	}

	@Test
	public function testIsNotNull_WithNullValue_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat(null, Matchers.isNotNull()), AssertionError);
	}

	// Composite Matchers Tests

	@Test
	public function testAllOf_WithAllMatchingConditions():Void {
		Assert.assertThat("hello world", Matchers.allOf([Matchers.startsWith("hello"), Matchers.endsWith("world"), Matchers.contains(" ")]));
	}

	@Test
	public function testAllOf_WithOneNonMatchingCondition_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("hello world", Matchers.allOf([
			Matchers.startsWith("hello"),
			Matchers.endsWith("universe"), // This will fail
			Matchers.contains(" ")
		])), AssertionError);
	}

	@Test
	public function testAllOf_WithEmptyMatchers():Void {
		Assert.assertThat("anything", Matchers.allOf([]));
	}

	@Test
	public function testAnyOf_WithOneMatchingCondition():Void {
		Assert.assertThat("hello world", Matchers.anyOf([
			Matchers.startsWith("goodbye"), // This will fail
			Matchers.endsWith("world"), // This will pass
			Matchers.contains("xyz") // This will fail
		]));
	}

	@Test
	public function testAnyOf_WithNoMatchingConditions_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("hello world", Matchers.anyOf([
			Matchers.startsWith("goodbye"),
			Matchers.endsWith("universe"),
			Matchers.contains("xyz")
		])), AssertionError);
	}

	@Test
	public function testAnyOf_WithEmptyMatchers_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("anything", Matchers.anyOf([])), AssertionError);
	}

	@Test
	public function testNot_WithNonMatchingMatcher():Void {
		Assert.assertThat("hello world", Matchers.not(Matchers.startsWith("goodbye")));
		Assert.assertThat("hello", Matchers.not(Matchers.contains("xyz")));
	}

	@Test
	public function testNot_WithMatchingMatcher_ThrowsError():Void {
		Assert.assertThrows(() -> Assert.assertThat("hello world", Matchers.not(Matchers.startsWith("hello"))), AssertionError);
	}

	// Complex Composite Matchers Tests

	@Test
	public function testNestedCompositeMatchers():Void {
		Assert.assertThat("hello world", Matchers.allOf([
			Matchers.anyOf([Matchers.startsWith("hi"), Matchers.startsWith("hello")]),
			Matchers.not(Matchers.contains("xyz"))
		]));
	}

	@Test
	public function testMatcherDescriptions():Void {
		var matcher = Matchers.startsWith("hello");
		Assert.assertEquals('String should start with "hello"', matcher.describe());

		var endsMatcher = Matchers.endsWith("world");
		Assert.assertEquals('String should end with "world"', endsMatcher.describe());

		var containsMatcher = Matchers.contains("test");
		Assert.assertEquals('String should contain "test"', containsMatcher.describe());
	}

	@Test
	public function testMatcherExpectedValues():Void {
		var matcher = Matchers.startsWith("hello");
		Assert.assertEquals('string starting with "hello"', matcher.expected());

		var nullMatcher = Matchers.isNull();
		Assert.assertEquals(null, nullMatcher.expected());

		var notNullMatcher = Matchers.isNotNull();
		Assert.assertEquals("not null", notNullMatcher.expected());
	}

	// Edge Cases

	@Test
	@Tag("edge-case")
	public function testStringMatchers_WithUnicodeStrings():Void {
		Assert.assertThat("héllo wörld", Matchers.startsWith("héllo"));
		Assert.assertThat("test 测试", Matchers.endsWith("测试"));
		Assert.assertThat("emoji 🎉 test", Matchers.contains("🎉"));
	}

	@Test
	@Tag("edge-case")
	public function testStringMatchers_WithSpecialCharacters():Void {
		Assert.assertThat("line1\nline2", Matchers.contains("\n"));
		Assert.assertThat("tab\there", Matchers.contains("\t"));
		Assert.assertThat("quote\"test", Matchers.contains("\""));
	}

	@Test
	@Tag("edge-case")
	public function testArrayMatchers_WithDifferentTypes():Void {
		var mixedArray:Array<Dynamic> = [1, "two", 3.0];
		Assert.assertThat(mixedArray, Matchers.containsItem("two"));
		var boolArray:Array<Dynamic> = [true, false, null];
		Assert.assertThat(boolArray, Matchers.containsItem(null));
	}

	@Test
	@Tag("edge-case")
	public function testCaseSensitivity():Void {
		Assert.assertThrows(() -> Assert.assertThat("Hello", Matchers.startsWith("hello")), AssertionError);
		Assert.assertThrows(() -> Assert.assertThat("WORLD", Matchers.endsWith("world")), AssertionError);
	}
}
