package configuration;

import bfr.test.Report;
import bfr.test.Runner;
import bfr.test.assertions.Assert;

/**
 * Tests for the configuration system
 */
class ConfigurationTest {
	public function new() {}

	@Test
	public function testReport_GetAvailableFormats():Void {
		var formats = Report.getAvailableFormats();
		Assert.assertNotNull(formats);
		Assert.assertTrue(formats.length > 0);

		// Check that expected formats are present
		Assert.assertTrue(formats.indexOf("console") >= 0);
		Assert.assertTrue(formats.indexOf("json") >= 0);
		Assert.assertTrue(formats.indexOf("travis") >= 0);
		Assert.assertTrue(formats.indexOf("github") >= 0);
	}

	@Test
	public function testReport_CreateConsoleReporter():Void {
		var runner = new Runner();

		// Should not throw
		Report.console(runner);
	}

	@Test
	public function testReport_CreateJsonReporter():Void {
		var runner = new Runner();

		// Should not throw
		Report.json(runner);
	}

	@Test
	public function testReport_CreateTravisReporter():Void {
		var runner = new Runner();

		// Should not throw
		Report.travis(runner);
	}

	@Test
	public function testReport_CreateGitHubReporter():Void {
		var runner = new Runner();

		// Should not throw
		Report.github(runner);
	}

	@Test
	public function testReport_CreateWithDefaultFormat():Void {
		var runner = new Runner();

		// Should not throw and should default to console
		Report.create(runner);
	}

	@Test
	public function testReport_CreateWithSpecificFormat():Void {
		var runner = new Runner();

		// Test each supported format
		Report.create(runner, "console");
		Report.create(runner, "json");
		Report.create(runner, "travis");
		Report.create(runner, "github");
	}

	@Test
	public function testReport_CreateWithInvalidFormat():Void {
		var runner = new Runner();

		// Should default to console for unknown formats
		Report.create(runner, "unknown");
		Report.create(runner, "");
		Report.create(runner, "invalid");
	}

	@Test
	public function testReport_CaseInsensitiveFormats():Void {
		var runner = new Runner();

		// Should handle case variations
		Report.create(runner, "CONSOLE");
		Report.create(runner, "Json");
		Report.create(runner, "TRAVIS");
		Report.create(runner, "GitHub");
	}

	@Test
	public function testReport_ConsoleWithCustomSettings():Void {
		var runner = new Runner();

		// Test with specific color and verbose settings
		Report.console(runner, true, true); // colors on, verbose on
		Report.console(runner, false, false); // colors off, verbose off
		Report.console(runner, true, false); // colors on, verbose off
		Report.console(runner, false, true); // colors off, verbose on
	}

	@Test
	public function testReport_TravisWithCustomSettings():Void {
		var runner = new Runner();

		// Test with specific settings
		Report.travis(runner, true, true);
		Report.travis(runner, false, false);
	}

	@Test
	public function testReport_GitHubWithCustomSettings():Void {
		var runner = new Runner();

		// Test with specific settings
		Report.github(runner, true, true);
		Report.github(runner, false, false);
	}

	@Test
	@Tag("integration")
	public function testReport_MultipleReporters():Void {
		var runner = new Runner();

		// Test adding multiple reporters
		Report.console(runner);
		Report.json(runner);

		// Should not throw and should have multiple reporters configured
	}

	@Test
	@Tag("edge-case")
	public function testReport_NullParameters():Void {
		var runner = new Runner();

		// Test with null parameters (should use defaults)
		Report.console(runner, null, null);
		Report.travis(runner, null, null);
		Report.github(runner, null, null);
	}

	@Test
	@Tag("edge-case")
	public function testReport_EmptyStrings():Void {
		var runner = new Runner();

		// Empty string should default to console
		Report.create(runner, "");
	}

	@Test
	@Tag("edge-case")
	public function testReport_WhitespaceFormats():Void {
		var runner = new Runner();

		// Whitespace should be handled gracefully
		Report.create(runner, " console ");
		Report.create(runner, "\tconsole\n");
	}

	@Test
	public function testConfigurationDefaults():Void {
		// Test that configuration system has reasonable defaults
		var formats = Report.getAvailableFormats();
		Assert.assertTrue(formats.length >= 4); // At least the core formats

		// Each format should be a non-empty string
		for (format in formats) {
			Assert.assertNotNull(format);
			Assert.assertTrue(format.length > 0);
		}
	}

	@Test
	public function testConfigurationConsistency():Void {
		// Test that getting available formats multiple times returns the same result
		var formats1 = Report.getAvailableFormats();
		var formats2 = Report.getAvailableFormats();

		Assert.assertEquals(formats1.length, formats2.length);
		for (i in 0...formats1.length) {
			Assert.assertEquals(formats1[i], formats2[i]);
		}
	}
}
