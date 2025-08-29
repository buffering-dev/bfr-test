package bfr.test.discovery;

import bfr.test.annotations.TestInfo;
import bfr.test.runner.TestRunner;

/**
 * Runtime test discovery system that automatically finds and registers test classes
 * This replaces the manual test registration pattern
 */
class TestDiscovery {
	/**
	 * List of test classes to discover. This can be customized by modifying this array
	 * or by calling registerAdditionalTestClass() before running tests.
	 */
	public static var testClasses:Array<Class<Dynamic>> = [
		// Core test classes
		tests.ExampleTest,
		tests.AssertionTest,
		// Reporter test classes
		tests.bfr.test.reporters.ConsoleReporterTest,
		tests.bfr.test.reporters.JsonStreamReporterTest,
		tests.bfr.test.reporters.TravisReporterTest,
		tests.bfr.test.reporters.GitHubReporterTest
	];

	/**
	 * Discover and register all test classes automatically
	 * This uses reflection to find test methods marked with @Test metadata
	 */
	public static function discoverAndRegisterTests(runner:TestRunner):Void {
		for (testClass in testClasses) {
			registerTestClass(runner, testClass);
		}
	}

	/**
	 * Add an additional test class to be discovered
	 * This allows extending the test discovery at runtime
	 */
	public static function registerAdditionalTestClass(testClass:Class<Dynamic>):Void {
		if (testClasses.indexOf(testClass) == -1) {
			testClasses.push(testClass);
		}
	}

	/**
	 * Register a single test class using reflection to discover test methods
	 */
	static function registerTestClass(runner:TestRunner, testClass:Class<Dynamic>):Void {
		var className = Type.getClassName(testClass);
		var shortName = className.split('.').pop();

		var instance = Type.createInstance(testClass, []);
		var tests = discoverTestMethods(testClass);

		if (tests.length > 0) {
			var suite = new bfr.test.runner.TestRunner.TestSuite(shortName, instance, tests);
			runner.addTestSuite(suite);
		}
	}

	/**
	 * Discover test methods in a class using reflection
	 */
	static function discoverTestMethods(testClass:Class<Dynamic>):Array<TestInfo> {
		var tests:Array<TestInfo> = [];

		#if js
		// For JavaScript, we need to check the metadata differently
		var meta = Reflect.field(testClass, "__meta__");
		if (meta != null && Reflect.hasField(meta, "fields")) {
			var fields = Reflect.field(meta, "fields");
			for (fieldName in Reflect.fields(fields)) {
				var fieldMeta = Reflect.field(fields, fieldName);
				if (fieldMeta != null && Reflect.hasField(fieldMeta, "Test")) {
					tests.push(createTestInfoFromReflection(fieldName, fieldMeta));
				}
			}
		}
		#else
		// For other platforms, use standard reflection
		var rtti = haxe.rtti.Meta.getFields(testClass);
		for (fieldName in Reflect.fields(rtti)) {
			var fieldMeta = Reflect.field(rtti, fieldName);
			if (fieldMeta != null && Reflect.hasField(fieldMeta, "Test")) {
				tests.push(createTestInfoFromReflection(fieldName, fieldMeta));
			}
		}
		#end

		return tests;
	}

	/**
	 * Create TestInfo from reflection metadata
	 */
	static function createTestInfoFromReflection(methodName:String, meta:Dynamic):TestInfo {
		var isAsync = Reflect.hasField(meta, "AsyncTest");
		var timeout = 5000.0;
		var tags:Array<String> = [];
		var skip = false;
		var skipReason = "";

		// Extract timeout from AsyncTest
		if (isAsync && Reflect.hasField(meta, "AsyncTest")) {
			var asyncMeta = Reflect.field(meta, "AsyncTest");
			if (asyncMeta != null && Std.isOfType(asyncMeta, Array)) {
				var arr:Array<Dynamic> = cast asyncMeta;
				if (arr.length > 0 && Std.isOfType(arr[0], Float)) {
					timeout = arr[0];
				}
			}
		}

		// Extract timeout from separate Timeout metadata
		if (Reflect.hasField(meta, "Timeout")) {
			var timeoutMeta = Reflect.field(meta, "Timeout");
			if (timeoutMeta != null && Std.isOfType(timeoutMeta, Array)) {
				var arr:Array<Dynamic> = cast timeoutMeta;
				if (arr.length > 0 && Std.isOfType(arr[0], Float)) {
					timeout = arr[0];
				}
			}
		}

		// Extract tags
		if (Reflect.hasField(meta, "Tag")) {
			var tagMeta = Reflect.field(meta, "Tag");
			if (tagMeta != null && Std.isOfType(tagMeta, Array)) {
				var arr:Array<Dynamic> = cast tagMeta;
				for (tag in arr) {
					if (Std.isOfType(tag, String)) {
						tags.push(tag);
					}
				}
			}
		}

		// Extract skip information
		if (Reflect.hasField(meta, "Skip")) {
			skip = true;
			var skipMeta = Reflect.field(meta, "Skip");
			if (skipMeta != null && Std.isOfType(skipMeta, Array)) {
				var arr:Array<Dynamic> = cast skipMeta;
				if (arr.length > 0 && Std.isOfType(arr[0], String)) {
					skipReason = arr[0];
				}
			}
		}

		return new TestInfo(methodName, isAsync, timeout, tags, [], [], false, skip, skipReason);
	}
}
