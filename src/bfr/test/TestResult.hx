package bfr.test;

/**
 * Represents the result of a single test execution
 */
class TestResult {
	public final name:String;
	public final status:TestStatus;
	public final durationMs:Float;
	public final platform:String;
	public final tags:Array<String>;
	public final message:String;
	public final stackTrace:String;
	public final coverage:TestCoverage;
	public final startTime:Float;
	public final endTime:Float;

	public function new(name:String, status:TestStatus, durationMs:Float, platform:String, tags:Array<String>, ?message:String, ?stackTrace:String,
			?coverage:TestCoverage, ?startTime:Float, ?endTime:Float) {
		this.name = name;
		this.status = status;
		this.durationMs = durationMs;
		this.platform = platform;
		this.tags = tags != null ? tags : [];
		this.message = message != null ? message : "";
		this.stackTrace = stackTrace != null ? stackTrace : "";
		this.coverage = coverage;
		this.startTime = startTime != null ? startTime : 0;
		this.endTime = endTime != null ? endTime : 0;
	}

	/**
	 * Convert this result to a JSON object for streaming output
	 */
	public function toJson():Dynamic {
		var json:Dynamic = {
			name: name,
			status: Std.string(status).toLowerCase(),
			durationMs: durationMs,
			platform: platform,
			tags: tags
		};

		if (message.length > 0) {
			json.message = message;
		}

		if (stackTrace.length > 0) {
			json.stackTrace = stackTrace;
		}

		if (coverage != null) {
			json.coverage = coverage.toJson();
		}

		if (startTime > 0) {
			json.startTime = startTime;
		}

		if (endTime > 0) {
			json.endTime = endTime;
		}

		return json;
	}
}
