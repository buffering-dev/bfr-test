package bfr.test.discovery;

import bfr.test.annotations.TestInfo;
import bfr.test.runner.TestRunner;

/**
	Represents any test class that can be discovered and run
**/
typedef TestClass = Class<Dynamic>;

/**
	Runtime test discovery system that automatically finds and registers test classes
	Replaces manual test registration for better maintainability
**/
class TestDiscovery {
	/** Default timeout for test methods in milliseconds **/
	static final DEFAULT_TIMEOUT_MS = 5000.0;

	/**
		Test classes to discover. Modify this array or call registerAdditionalTestClass()
		before running tests to customize discovery
	**/
	public static final testClasses:Array<TestClass> = [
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
		Discover and register all test classes automatically
		Uses reflection to find test methods marked with @Test metadata

		@param runner The test runner to register tests with
	**/
	public static function discoverAndRegisterTests(runner:TestRunner):Void {
		for (testClass in testClasses) {
			registerTestClass(runner, testClass);
		}
	}

	/**
		Add additional test class to be discovered
		Allows extending test discovery at runtime

		@param testClass The test class to register for discovery
	**/
	public static function registerAdditionalTestClass(testClass:TestClass):Void {
		if (testClasses.indexOf(testClass) == -1) {
			testClasses.push(testClass);
		}
	}

	/**
		Register single test class using reflection to discover test methods

		@param runner The test runner to add the test suite to
		@param testClass The test class to register
	**/
	static function registerTestClass(runner:TestRunner, testClass:TestClass):Void {
		final className = Type.getClassName(testClass);
		final shortName = className.split('.').pop();

		final instance = Type.createInstance(testClass, []);
		final tests = discoverTestMethods(testClass);

		if (tests.length > 0) {
			final suite = new bfr.test.runner.TestRunner.TestSuite(shortName, instance, tests);
			runner.addTestSuite(suite);
		}
	}

	/**
		Discover test methods in class using reflection

		@param testClass The test class to analyze
		@return Array of TestInfo objects for discovered test methods
	**/
	static function discoverTestMethods(testClass:TestClass):Array<TestInfo> {
		final tests:Array<TestInfo> = [];

		#if js
		final jsMetadata = getJavaScriptMetadata(testClass);
		if (jsMetadata != null) {
			processMetadataFields(jsMetadata, tests);
		}
		#else
		final rttiMetadata = haxe.rtti.Meta.getFields(testClass);
		processMetadataFields(rttiMetadata, tests);
		#end

		return tests;
	}

	/**
		Extract metadata from JavaScript platform
		Necessary because JS metadata structure differs from other platforms

		@param testClass The test class to extract metadata from
		@return Metadata fields or null if not found
	**/
	static function getJavaScriptMetadata(testClass:TestClass):Dynamic {
		final meta = Reflect.field(testClass, "__meta__");
		if (meta != null && Reflect.hasField(meta, "fields")) {
			return Reflect.field(meta, "fields");
		}
		return null;
	}

	/**
		Process metadata fields and add test methods to tests array

		@param metadataFields The metadata fields to process
		@param tests The array to add discovered tests to (mutated)
	**/
	static function processMetadataFields(metadataFields:Dynamic, tests:Array<TestInfo>):Void {
		for (fieldName in Reflect.fields(metadataFields)) {
			final fieldMeta = Reflect.field(metadataFields, fieldName);
			if (hasTestAnnotation(fieldMeta)) {
				final testInfo = createTestInfoFromReflection(fieldName, fieldMeta);
				tests.push(testInfo);
			}
		}
	}

	/**
		Check if field metadata contains Test annotation

		@param fieldMeta The field metadata to check
		@return True if field has Test annotation
	**/
	static function hasTestAnnotation(fieldMeta:Dynamic):Bool {
		return fieldMeta != null && Reflect.hasField(fieldMeta, "Test");
	}

	/**
		Create TestInfo from reflection metadata

		@param methodName The name of the test method
		@param meta The metadata for the method
		@return TestInfo object with extracted configuration
	**/
	static function createTestInfoFromReflection(methodName:String, meta:Dynamic):TestInfo {
		final isAsync = Reflect.hasField(meta, "AsyncTest");
		final timeout = extractTimeout(meta);
		final tags = extractTags(meta);
		final skipInfo = extractSkipInfo(meta);

		return new TestInfo(methodName, isAsync, timeout, tags, [], [], false, skipInfo.skip, skipInfo.reason);
	}

	/**
		Extract timeout value from metadata
		Checks multiple sources for timeout configuration

		@param meta The metadata to extract timeout from
		@return Timeout in milliseconds or default if not found
	**/
	static function extractTimeout(meta:Dynamic):Float {
		final timeoutSources = ["AsyncTest", "Timeout"];

		for (source in timeoutSources) {
			if (Reflect.hasField(meta, source)) {
				final timeoutValue = extractNumericMetaValue(meta, source);
				if (timeoutValue != null) {
					return timeoutValue;
				}
			}
		}

		return DEFAULT_TIMEOUT_MS; // Fallback when no timeout specified
	}

	/**
		Extract tags from metadata

		@param meta The metadata to extract tags from
		@return Array of tag strings
	**/
	static function extractTags(meta:Dynamic):Array<String> {
		final tags:Array<String> = [];

		if (Reflect.hasField(meta, "Tag")) {
			final tagMeta = Reflect.field(meta, "Tag");
			if (Std.isOfType(tagMeta, Array)) {
				final arr:Array<Dynamic> = cast tagMeta;
				for (tag in arr) {
					if (Std.isOfType(tag, String)) {
						tags.push(tag);
					}
				}
			}
		}

		return tags;
	}

	/**
		Extract skip information from metadata

		@param meta The metadata to extract skip info from
		@return Object with skip flag and reason
	**/
	static function extractSkipInfo(meta:Dynamic):{skip:Bool, reason:String} {
		if (!Reflect.hasField(meta, "Skip")) {
			return {skip: false, reason: ""};
		}

		final skipMeta = Reflect.field(meta, "Skip");
		if (Std.isOfType(skipMeta, Array)) {
			final arr:Array<Dynamic> = cast skipMeta;
			final reason = (arr.length > 0 && Std.isOfType(arr[0], String)) ? arr[0] : "";
			return {skip: true, reason: reason};
		}

		return {skip: true, reason: ""};
	}

	/**
		Extract numeric value from metadata array

		@param meta The metadata object
		@param field The field name to extract from
		@return Numeric value or null if not found
	**/
	static function extractNumericMetaValue(meta:Dynamic, field:String):Null<Float> {
		final metaValue = Reflect.field(meta, field);
		if (Std.isOfType(metaValue, Array)) {
			final arr:Array<Dynamic> = cast metaValue;
			if (arr.length > 0 && Std.isOfType(arr[0], Float)) {
				return arr[0];
			}
		}
		return null;
	}
}
