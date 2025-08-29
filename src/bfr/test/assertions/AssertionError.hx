package bfr.test.assertions;

/**
 * Exception thrown when an assertion fails
 */
class AssertionError extends haxe.Exception {
	public final expected:Dynamic;
	public final actual:Dynamic;
	public final operatorType:String;

	public function new(message:String, ?expected:Dynamic, ?actual:Dynamic, ?operatorType:String) {
		super(message);
		this.expected = expected;
		this.actual = actual;
		this.operatorType = operatorType != null ? operatorType : "==";
	}

	override public function toString():String {
		var msg = message;
		if (expected != null || actual != null) {
			msg += '\nExpected: ${expected}\nActual: ${actual}';
		}
		return msg;
	}
}
