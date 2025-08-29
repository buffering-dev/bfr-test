package bfr.test.matchers;

/**
 * Built-in matchers for common assertions
 */
class Matchers {
	/**
	 * Matcher that checks if a string starts with a prefix
	 */
	public static function startsWith(prefix:String):Matcher<String> {
		return new StringStartsWithMatcher(prefix);
	}

	/**
	 * Matcher that checks if a string ends with a suffix
	 */
	public static function endsWith(suffix:String):Matcher<String> {
		return new StringEndsWithMatcher(suffix);
	}

	/**
	 * Matcher that checks if a string contains a substring
	 */
	public static function contains(substring:String):Matcher<String> {
		return new StringContainsMatcher(substring);
	}

	/**
	 * Matcher that checks if a string matches a regex
	 */
	public static function matchesRegex(pattern:EReg):Matcher<String> {
		return new RegexMatcher(pattern);
	}

	/**
	 * Matcher that checks if an array contains an item
	 */
	public static function containsItem<T>(item:T):Matcher<Array<T>> {
		return new ArrayContainsMatcher(item);
	}

	/**
	 * Matcher that checks if a value is null
	 */
	public static function isNull<T>():Matcher<T> {
		return new NullMatcher<T>();
	}

	/**
	 * Matcher that checks if a value is not null
	 */
	public static function isNotNull<T>():Matcher<T> {
		return new NotNullMatcher<T>();
	}

	/**
	 * Matcher that combines multiple matchers with AND logic
	 */
	public static function allOf<T>(matchers:Array<Matcher<T>>):Matcher<T> {
		return new AllOfMatcher(matchers);
	}

	/**
	 * Matcher that combines multiple matchers with OR logic
	 */
	public static function anyOf<T>(matchers:Array<Matcher<T>>):Matcher<T> {
		return new AnyOfMatcher(matchers);
	}

	/**
	 * Matcher that negates another matcher
	 */
	public static function not<T>(matcher:Matcher<T>):Matcher<T> {
		return new NotMatcher(matcher);
	}
}

class StringStartsWithMatcher implements Matcher<String> {
	final prefix:String;

	public function new(prefix:String) {
		this.prefix = prefix;
	}

	public function matches(value:String):Bool {
		return value != null && value.substr(0, prefix.length) == prefix;
	}

	public function describe():String {
		return 'String should start with "${prefix}"';
	}

	public function expected():Dynamic {
		return 'string starting with "${prefix}"';
	}
}

class StringEndsWithMatcher implements Matcher<String> {
	final suffix:String;

	public function new(suffix:String) {
		this.suffix = suffix;
	}

	public function matches(value:String):Bool {
		return value != null && value.substr(value.length - suffix.length) == suffix;
	}

	public function describe():String {
		return 'String should end with "${suffix}"';
	}

	public function expected():Dynamic {
		return 'string ending with "${suffix}"';
	}
}

class StringContainsMatcher implements Matcher<String> {
	final substring:String;

	public function new(substring:String) {
		this.substring = substring;
	}

	public function matches(value:String):Bool {
		return value != null && value.indexOf(substring) >= 0;
	}

	public function describe():String {
		return 'String should contain "${substring}"';
	}

	public function expected():Dynamic {
		return 'string containing "${substring}"';
	}
}

class RegexMatcher implements Matcher<String> {
	final pattern:EReg;

	public function new(pattern:EReg) {
		this.pattern = pattern;
	}

	public function matches(value:String):Bool {
		return value != null && pattern.match(value);
	}

	public function describe():String {
		return 'String should match pattern';
	}

	public function expected():Dynamic {
		return 'string matching pattern';
	}
}

class ArrayContainsMatcher<T> implements Matcher<Array<T>> {
	final item:T;

	public function new(item:T) {
		this.item = item;
	}

	public function matches(value:Array<T>):Bool {
		if (value == null)
			return false;
		for (element in value) {
			if (element == item)
				return true;
		}
		return false;
	}

	public function describe():String {
		return 'Array should contain ${item}';
	}

	public function expected():Dynamic {
		return 'array containing ${item}';
	}
}

class NullMatcher<T> implements Matcher<T> {
	public function new() {}

	public function matches(value:T):Bool {
		return value == null;
	}

	public function describe():String {
		return "Value should be null";
	}

	public function expected():Dynamic {
		return null;
	}
}

class NotNullMatcher<T> implements Matcher<T> {
	public function new() {}

	public function matches(value:T):Bool {
		return value != null;
	}

	public function describe():String {
		return "Value should not be null";
	}

	public function expected():Dynamic {
		return "not null";
	}
}

class AllOfMatcher<T> implements Matcher<T> {
	final matchers:Array<Matcher<T>>;

	public function new(matchers:Array<Matcher<T>>) {
		this.matchers = matchers;
	}

	public function matches(value:T):Bool {
		for (matcher in matchers) {
			if (!matcher.matches(value))
				return false;
		}
		return true;
	}

	public function describe():String {
		var descriptions = matchers.map(m -> m.describe());
		return "All of: " + descriptions.join(" AND ");
	}

	public function expected():Dynamic {
		return "all conditions met";
	}
}

class AnyOfMatcher<T> implements Matcher<T> {
	final matchers:Array<Matcher<T>>;

	public function new(matchers:Array<Matcher<T>>) {
		this.matchers = matchers;
	}

	public function matches(value:T):Bool {
		for (matcher in matchers) {
			if (matcher.matches(value))
				return true;
		}
		return false;
	}

	public function describe():String {
		var descriptions = matchers.map(m -> m.describe());
		return "Any of: " + descriptions.join(" OR ");
	}

	public function expected():Dynamic {
		return "any condition met";
	}
}

class NotMatcher<T> implements Matcher<T> {
	final matcher:Matcher<T>;

	public function new(matcher:Matcher<T>) {
		this.matcher = matcher;
	}

	public function matches(value:T):Bool {
		return !matcher.matches(value);
	}

	public function describe():String {
		return "NOT (" + matcher.describe() + ")";
	}

	public function expected():Dynamic {
		return "not " + matcher.expected();
	}
}
