package bfr.test;

/**
 * Platform detection utilities for the bfr.test framework
 */
class Platform {
	/**
	 * Get the current platform name
	 */
	public static function getName():String {
		#if js
		#if nodejs
		return "node";
		#else
		return "js";
		#end
		#elseif cpp
		return "cpp";
		#elseif java
		return "java";
		#elseif cs
		return "cs";
		#elseif python
		return "python";
		#elseif php
		return "php";
		#elseif lua
		return "lua";
		#elseif neko
		return "neko";
		#elseif hl
		return "hl";
		#elseif eval
		return "eval";
		#else
		return "unknown";
		#end
	}
}
