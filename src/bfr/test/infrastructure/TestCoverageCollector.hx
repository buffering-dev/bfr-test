package bfr.test.infrastructure;

import bfr.test.TestCoverage;

/**
 * Collects test coverage information
 */
class TestCoverageCollector {
	final coverageEnabled:Bool;

	public function new(coverageEnabled:Bool = false) {
		this.coverageEnabled = coverageEnabled;
	}

	public function collectCoverage():TestCoverage {
		return coverageEnabled ? new TestCoverage() : null;
	}
}
