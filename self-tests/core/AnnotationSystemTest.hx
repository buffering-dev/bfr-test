package core;

import bfr.test.annotations.TestInfo;
import bfr.test.assertions.Assert;

/**
 * Tests for the annotation and metadata system
 */
class AnnotationSystemTest {
	public function new() {}

	@Test
	public function testTestInfo_Construction():Void {
		var testInfo = new TestInfo("testMethod");

		Assert.assertEquals("testMethod", testInfo.methodName);
		Assert.assertFalse(testInfo.isAsync);
		Assert.assertEquals(5000.0, testInfo.timeout);
		Assert.assertEquals(0, testInfo.tags.length);
		Assert.assertEquals(0, testInfo.dependencies.length);
		Assert.assertEquals(0, testInfo.testCases.length);
		Assert.assertFalse(testInfo.isPropertyTest);
		Assert.assertFalse(testInfo.skip);
		Assert.assertEquals("", testInfo.skipReason);
	}

	@Test
	public function testTestInfo_WithAllParameters():Void {
		var testInfo = new TestInfo("asyncTest", true, // isAsync
			10000.0, // timeout
			["slow", "integration"], // tags
			["setupTest"], // dependencies
			[{param: "value"}], // testCases
			true, // isPropertyTest
			true, // skip
			"Not implemented yet" // skipReason
		);

		Assert.assertEquals("asyncTest", testInfo.methodName);
		Assert.assertTrue(testInfo.isAsync);
		Assert.assertEquals(10000.0, testInfo.timeout);
		Assert.assertEquals(2, testInfo.tags.length);
		Assert.assertTrue(testInfo.hasTag("slow"));
		Assert.assertTrue(testInfo.hasTag("integration"));
		Assert.assertEquals(1, testInfo.dependencies.length);
		Assert.assertEquals(1, testInfo.testCases.length);
		Assert.assertTrue(testInfo.isPropertyTest);
		Assert.assertTrue(testInfo.skip);
		Assert.assertEquals("Not implemented yet", testInfo.skipReason);
	}

	@Test
	public function testTestInfo_GetFullName():Void {
		var testInfo = new TestInfo("methodName");
		Assert.assertEquals("methodName", testInfo.getFullName());
	}

	@Test
	public function testTestInfo_HasTag():Void {
		var testInfo = new TestInfo("test", false, 5000, ["unit", "fast"]);

		Assert.assertTrue(testInfo.hasTag("unit"));
		Assert.assertTrue(testInfo.hasTag("fast"));
		Assert.assertFalse(testInfo.hasTag("slow"));
		Assert.assertFalse(testInfo.hasTag("integration"));
	}

	@Test
	public function testTestInfo_HasDependencies():Void {
		var noDeps = new TestInfo("test1");
		Assert.assertFalse(noDeps.hasDependencies());

		var withDeps = new TestInfo("test2", false, 5000, null, ["setup"]);
		Assert.assertTrue(withDeps.hasDependencies());
	}

	@Test
	public function testTestInfo_HasTestCases():Void {
		var noCases = new TestInfo("test1");
		Assert.assertFalse(noCases.hasTestCases());

		var withCases = new TestInfo("test2", false, 5000, null, null, [1, 2, 3]);
		Assert.assertTrue(withCases.hasTestCases());
	}

	@Test
	public function testTestInfo_WithNullCollections():Void {
		var testInfo = new TestInfo("test", false, 5000, null, null, null);

		Assert.assertEquals(0, testInfo.tags.length);
		Assert.assertEquals(0, testInfo.dependencies.length);
		Assert.assertEquals(0, testInfo.testCases.length);
		Assert.assertFalse(testInfo.hasTag("any"));
		Assert.assertFalse(testInfo.hasDependencies());
		Assert.assertFalse(testInfo.hasTestCases());
	}

	@Test
	public function testTestInfo_WithEmptyCollections():Void {
		var testInfo = new TestInfo("test", false, 5000, [], [], []);

		Assert.assertEquals(0, testInfo.tags.length);
		Assert.assertEquals(0, testInfo.dependencies.length);
		Assert.assertEquals(0, testInfo.testCases.length);
		Assert.assertFalse(testInfo.hasTag("any"));
		Assert.assertFalse(testInfo.hasDependencies());
		Assert.assertFalse(testInfo.hasTestCases());
	}

	@Test
	@Tag("edge-case")
	public function testTestInfo_WithLongTimeout():Void {
		var testInfo = new TestInfo("longTest", true, 300000.0); // 5 minutes
		Assert.assertEquals(300000.0, testInfo.timeout);
	}

	@Test
	@Tag("edge-case")
	public function testTestInfo_WithZeroTimeout():Void {
		var testInfo = new TestInfo("instantTest", false, 0.0);
		Assert.assertEquals(0.0, testInfo.timeout);
	}

	@Test
	@Tag("edge-case")
	public function testTestInfo_WithManyTags():Void {
		var manyTags = ["tag1", "tag2", "tag3", "tag4", "tag5", "tag6", "tag7", "tag8", "tag9", "tag10"];
		var testInfo = new TestInfo("multiTagTest", false, 5000, manyTags);

		Assert.assertEquals(10, testInfo.tags.length);
		for (tag in manyTags) {
			Assert.assertTrue(testInfo.hasTag(tag));
		}
	}

	@Test
	@Tag("edge-case")
	public function testTestInfo_WithSpecialCharacterTags():Void {
		var specialTags = ["tag-with-dash", "tag_with_underscore", "tag.with.dots", "tag123"];
		var testInfo = new TestInfo("specialTagTest", false, 5000, specialTags);

		for (tag in specialTags) {
			Assert.assertTrue(testInfo.hasTag(tag));
		}
	}

	@Test
	@Tag("edge-case")
	public function testTestInfo_WithComplexTestCases():Void {
		var testCases = [
			{input: "hello", expected: "HELLO"},
			{input: "world", expected: "WORLD"},
			{input: "", expected: ""}
		];
		var testInfo = new TestInfo("parameterizedTest", false, 5000, null, null, testCases);

		Assert.assertTrue(testInfo.hasTestCases());
		Assert.assertEquals(3, testInfo.testCases.length);
	}

	@Test
	public function testTestInfo_SkipBehavior():Void {
		var skippedTest = new TestInfo("skippedTest", false, 5000, null, null, null, false, true, "Feature not ready");

		Assert.assertTrue(skippedTest.skip);
		Assert.assertEquals("Feature not ready", skippedTest.skipReason);
	}

	@Test
	public function testTestInfo_PropertyTestBehavior():Void {
		var propertyTest = new TestInfo("propertyBasedTest", false, 5000, null, null, null, true);

		Assert.assertTrue(propertyTest.isPropertyTest);
	}

	@Test
	public function testTestInfo_AsyncTestBehavior():Void {
		var asyncTest = new TestInfo("asyncTest", true, 10000);

		Assert.assertTrue(asyncTest.isAsync);
		Assert.assertEquals(10000.0, asyncTest.timeout);
	}
}
