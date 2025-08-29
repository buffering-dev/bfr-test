package bfr.test;

/**
 * Represents the possible states of a test execution
 */
enum TestStatus {
	Pending;
	Running;
	Passed;
	Failed;
	Skipped;
	Timeout;
	Error;
}
