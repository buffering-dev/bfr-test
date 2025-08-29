package platform;

import bfr.test.Platform;
import bfr.test.assertions.Assert;

/**
 * Tests for platform detection functionality
 */
class PlatformDetectionTest {
	public function new() {}

	@Test
	public function testGetName_ReturnsValidPlatform():Void {
		var platformName = Platform.getName();
		Assert.assertNotNull(platformName);
		Assert.assertTrue(platformName.length > 0);
	}

	@Test
	public function testGetName_ConsistentResults():Void {
		var platform1 = Platform.getName();
		var platform2 = Platform.getName();
		Assert.assertEquals(platform1, platform2);
	}

	@Test
	public function testGetName_KnownPlatforms():Void {
		var platformName = Platform.getName();
		var knownPlatforms = [
			"node",  "js",  "cpp", "java",   "cs", "python",
			 "php", "lua", "neko",   "hl", "eval", "unknown"
		];

		var isKnownPlatform = false;
		for (known in knownPlatforms) {
			if (platformName == known) {
				isKnownPlatform = true;
				break;
			}
		}

		Assert.assertTrue(isKnownPlatform, 'Platform "${platformName}" is not in the list of known platforms');
	}

	@Test
	@Tag("platform-specific")
	public function testCurrentPlatform():Void {
		var platformName = Platform.getName();

		// Test that we get the expected platform based on compile defines
		#if js
		#if nodejs
		Assert.assertEquals("node", platformName);
		#else
		Assert.assertEquals("js", platformName);
		#end
		#elseif cpp
		Assert.assertEquals("cpp", platformName);
		#elseif java
		Assert.assertEquals("java", platformName);
		#elseif cs
		Assert.assertEquals("cs", platformName);
		#elseif python
		Assert.assertEquals("python", platformName);
		#elseif php
		Assert.assertEquals("php", platformName);
		#elseif lua
		Assert.assertEquals("lua", platformName);
		#elseif neko
		Assert.assertEquals("neko", platformName);
		#elseif hl
		Assert.assertEquals("hl", platformName);
		#elseif eval
		Assert.assertEquals("eval", platformName);
		#else
		Assert.assertEquals("unknown", platformName);
		#end
	}

	@Test
	public function testPlatformName_NotEmpty():Void {
		var platformName = Platform.getName();
		Assert.assertFalse(platformName == "");
		Assert.assertTrue(platformName.length > 0);
	}

	@Test
	public function testPlatformName_LowerCase():Void {
		var platformName = Platform.getName();
		Assert.assertEquals(platformName.toLowerCase(), platformName);
	}

	@Test
	@Tag("edge-case")
	public function testPlatformName_NoSpecialCharacters():Void {
		var platformName = Platform.getName();
		// Platform names should only contain letters and possibly numbers
		for (i in 0...platformName.length) {
			var char = platformName.charAt(i);
			var isValid = (char >= 'a' && char <= 'z') || (char >= 'A' && char <= 'Z') || (char >= '0' && char <= '9');
			Assert.assertTrue(isValid, 'Platform name contains invalid character: "${char}"');
		}
	}

	@Test
	@Tag("integration")
	public function testPlatformIntegration():Void {
		var platformName = Platform.getName();

		// Test that platform detection works in integration scenarios
		Assert.assertNotNull(platformName);

		// Platform should be deterministic within a single run
		var platforms = [];
		for (i in 0...10) {
			platforms.push(Platform.getName());
		}

		for (platform in platforms) {
			Assert.assertEquals(platformName, platform);
		}
	}
}
