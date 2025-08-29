package bfr.test.annotations;

/**
 * Information about a test method extracted from metadata
 */
class TestInfo {
	public final methodName:String;
	public final isAsync:Bool;
	public final timeout:Float;
	public final tags:Array<String>;
	public final dependencies:Array<String>;
	public final testCases:Array<Dynamic>;
	public final isPropertyTest:Bool;
	public final skip:Bool;
	public final skipReason:String;

	public function new(methodName:String, isAsync:Bool = false, timeout:Float = 5000, ?tags:Array<String>, ?dependencies:Array<String>,
			?testCases:Array<Dynamic>, isPropertyTest:Bool = false, skip:Bool = false, skipReason:String = "") {
		this.methodName = methodName;
		this.isAsync = isAsync;
		this.timeout = timeout;
		this.tags = tags != null ? tags : [];
		this.dependencies = dependencies != null ? dependencies : [];
		this.testCases = testCases != null ? testCases : [];
		this.isPropertyTest = isPropertyTest;
		this.skip = skip;
		this.skipReason = skipReason;
	}

	public function getFullName():String {
		return methodName;
	}

	public function hasTag(tag:String):Bool {
		return tags.indexOf(tag) >= 0;
	}

	public function hasDependencies():Bool {
		return dependencies.length > 0;
	}

	public function hasTestCases():Bool {
		return testCases.length > 0;
	}
}
