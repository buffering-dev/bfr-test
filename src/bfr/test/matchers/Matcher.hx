package bfr.test.matchers;

/**
 * Interface for all matchers in the bfr.test framework
 */
interface Matcher<T> {
	/**
	 * Tests if the given value matches this matcher
	 */
	function matches(value:T):Bool;

	/**
	 * Returns a description of what this matcher expects
	 */
	function describe():String;

	/**
	 * Returns the expected value for error reporting
	 */
	function expected():Dynamic;
}
