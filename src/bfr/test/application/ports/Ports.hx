package bfr.test.application.ports;

import bfr.async.Promise;
import bfr.test.core.domain.TestConfiguration;
import bfr.test.core.domain.TestResult;

/**
 * Port for test execution use cases.
 * Defines the contract for executing tests without specifying implementation details.
 */
interface ITestExecutionPort {
	/**
	 * Execute a single test with the given configuration
	 */
	function executeTest(testSpec:TestSpecification, config:TestConfiguration):Promise<TestResult>;

	/**
	 * Execute multiple tests in sequence or parallel based on configuration
	 */
	function executeTests(testSpecs:Array<TestSpecification>, config:TestConfiguration):Promise<Array<TestResult>>;

	/**
	 * Cancel ongoing test execution
	 */
	function cancelExecution(reason:String):Promise<Bool>;

	/**
	 * Check if execution is currently running
	 */
	function isExecuting():Bool;
}

/**
 * Port for test discovery and filtering
 */
interface ITestDiscoveryPort {
	/**
	 * Discover all tests from the given source
	 */
	function discoverTests(source:TestSource):Promise<Array<TestSpecification>>;

	/**
	 * Filter tests based on configuration criteria
	 */
	function filterTests(tests:Array<TestSpecification>, config:TestConfiguration):Array<TestSpecification>;

	/**
	 * Organize tests into execution groups
	 */
	function organizeTests(tests:Array<TestSpecification>, config:TestConfiguration):Array<TestGroup>;
}

/**
 * Port for test result reporting and output
 */
interface IReportingPort {
	/**
	 * Report the start of test execution
	 */
	function reportExecutionStart(config:TestConfiguration, testCount:Int):Promise<Void>;

	/**
	 * Report the completion of a single test
	 */
	function reportTestCompletion(result:TestResult):Promise<Void>;

	/**
	 * Report the completion of all tests
	 */
	function reportExecutionCompletion(results:Array<TestResult>, summary:ExecutionSummary):Promise<Void>;

	/**
	 * Report errors or warnings during execution
	 */
	function reportIssue(issue:ExecutionIssue):Promise<Void>;
}

/**
 * Port for configuration management
 */
interface IConfigurationPort {
	/**
	 * Load configuration from various sources (files, environment, CLI args)
	 */
	function loadConfiguration(sources:Array<ConfigurationSource>):Promise<TestConfiguration>;

	/**
	 * Validate configuration and provide feedback on issues
	 */
	function validateConfiguration(config:TestConfiguration):Array<ConfigurationIssue>;

	/**
	 * Save configuration to a specified destination
	 */
	function saveConfiguration(config:TestConfiguration, destination:ConfigurationDestination):Promise<Void>;
}

/**
 * Port for platform abstraction
 */
interface IPlatformPort {
	/**
	 * Get platform-specific information
	 */
	function getPlatformInfo():PlatformInfo;

	/**
	 * Execute platform-specific operations
	 */
	function executePlatformOperation(operation:PlatformOperation):Promise<Dynamic>;

	/**
	 * Check platform capabilities
	 */
	function checkCapabilities():Array<PlatformCapability>;
}

/**
 * Port for resource management (files, network, etc.)
 */
interface IResourcePort {
	/**
	 * Read content from a resource
	 */
	function readResource(resource:ResourceIdentifier):Promise<String>;

	/**
	 * Write content to a resource
	 */
	function writeResource(resource:ResourceIdentifier, content:String):Promise<Void>;

	/**
	 * Check if a resource exists
	 */
	function resourceExists(resource:ResourceIdentifier):Promise<Bool>;

	/**
	 * List resources matching a pattern
	 */
	function listResources(pattern:ResourcePattern):Promise<Array<ResourceIdentifier>>;
}

// Supporting types for the ports

/**
 * Specification for a single test
 */
class TestSpecification {
	public final id:bfr.test.core.domain.TestResult.TestId;
	public final metadata:TestMetadata;
	public final implementation:TestImplementation;

	public function new(id:bfr.test.core.domain.TestResult.TestId, metadata:TestMetadata, implementation:TestImplementation) {
		this.id = id;
		this.metadata = metadata;
		this.implementation = implementation;
	}
}

/**
 * Metadata about a test
 */
class TestMetadata {
	public final tags:Array<String>;
	public final timeout:Null<Float>;
	public final dependencies:Array<String>;
	public final skipReason:Null<String>;
	public final description:Null<String>;

	public function new(tags:Array<String>, ?timeout:Float, ?dependencies:Array<String>, ?skipReason:String, ?description:String) {
		this.tags = tags != null ? tags : [];
		this.timeout = timeout;
		this.dependencies = dependencies != null ? dependencies : [];
		this.skipReason = skipReason;
		this.description = description;
	}
}

/**
 * Implementation details for a test
 */
class TestImplementation {
	public final instance:Dynamic;
	public final methodName:String;
	public final isAsync:Bool;
	public final setupMethods:Array<String>;
	public final teardownMethods:Array<String>;

	public function new(instance:Dynamic, methodName:String, isAsync:Bool, ?setupMethods:Array<String>, ?teardownMethods:Array<String>) {
		this.instance = instance;
		this.methodName = methodName;
		this.isAsync = isAsync;
		this.setupMethods = setupMethods != null ? setupMethods : [];
		this.teardownMethods = teardownMethods != null ? teardownMethods : [];
	}
}

/**
 * Source for test discovery
 */
class TestSource {
	public final type:TestSourceType;
	public final location:String;
	public final options:Map<String, Dynamic>;

	public function new(type:TestSourceType, location:String, ?options:Map<String, Dynamic>) {
		this.type = type;
		this.location = location;
		this.options = options != null ? options : new Map();
	}
}

/**
 * Types of test sources
 */
enum TestSourceType {
	Directory(recursive:Bool);
	File;
	Class;
	Package;
}

/**
 * Group of tests for organized execution
 */
class TestGroup {
	public final name:String;
	public final tests:Array<TestSpecification>;
	public final executionMode:ExecutionMode;

	public function new(name:String, tests:Array<TestSpecification>, executionMode:ExecutionMode) {
		this.name = name;
		this.tests = tests;
		this.executionMode = executionMode;
	}
}

/**
 * How tests in a group should be executed
 */
enum ExecutionMode {
	Sequential;
	Parallel(maxConcurrency:Int);
	Isolated;
}

/**
 * Summary of test execution
 */
class ExecutionSummary {
	public final totalTests:Int;
	public final passedTests:Int;
	public final failedTests:Int;
	public final skippedTests:Int;
	public final errorTests:Int;
	public final totalDuration:bfr.test.core.domain.TestResult.Duration;
	public final coverage:Null<CoverageSummary>;

	public function new(totalTests:Int, passedTests:Int, failedTests:Int, skippedTests:Int, errorTests:Int,
			totalDuration:bfr.test.core.domain.TestResult.Duration, ?coverage:CoverageSummary) {
		this.totalTests = totalTests;
		this.passedTests = passedTests;
		this.failedTests = failedTests;
		this.skippedTests = skippedTests;
		this.errorTests = errorTests;
		this.totalDuration = totalDuration;
		this.coverage = coverage;
	}

	public function isSuccess():Bool {
		return failedTests == 0 && errorTests == 0;
	}
}

/**
 * Coverage information summary
 */
class CoverageSummary {
	public final linesCovered:Int;
	public final totalLines:Int;
	public final branchesCovered:Int;
	public final totalBranches:Int;
	public final percentage:Float;

	public function new(linesCovered:Int, totalLines:Int, branchesCovered:Int, totalBranches:Int) {
		this.linesCovered = linesCovered;
		this.totalLines = totalLines;
		this.branchesCovered = branchesCovered;
		this.totalBranches = totalBranches;
		this.percentage = totalLines > 0 ? (linesCovered / totalLines) * 100 : 0;
	}
}

/**
 * Issues that occur during execution
 */
class ExecutionIssue {
	public final type:IssueType;
	public final message:String;
	public final context:Map<String, Dynamic>;

	public function new(type:IssueType, message:String, ?context:Map<String, Dynamic>) {
		this.type = type;
		this.message = message;
		this.context = context != null ? context : new Map();
	}
}

/**
 * Types of execution issues
 */
enum IssueType {
	Warning;
	Error;
	Performance;
	Configuration;
}

/**
 * Sources for configuration loading
 */
enum ConfigurationSource {
	EnvironmentVariables;
	CommandLineArguments(args:Array<String>);
	ConfigurationFile(path:String);
	Defaults;
}

/**
 * Issues with configuration
 */
class ConfigurationIssue {
	public final severity:IssueSeverity;
	public final property:String;
	public final message:String;
	public final suggestion:Null<String>;

	public function new(severity:IssueSeverity, property:String, message:String, ?suggestion:String) {
		this.severity = severity;
		this.property = property;
		this.message = message;
		this.suggestion = suggestion;
	}
}

/**
 * Severity levels for issues
 */
enum IssueSeverity {
	Info;
	Warning;
	Error;
}

/**
 * Destination for saving configuration
 */
enum ConfigurationDestination {
	File(path:String);
	EnvironmentFile(path:String);
	StandardOutput;
}

/**
 * Platform information
 */
class PlatformInfo {
	public final name:String;
	public final version:String;
	public final architecture:String;
	public final capabilities:Array<PlatformCapability>;

	public function new(name:String, version:String, architecture:String, capabilities:Array<PlatformCapability>) {
		this.name = name;
		this.version = version;
		this.architecture = architecture;
		this.capabilities = capabilities;
	}
}

/**
 * Platform capabilities
 */
enum PlatformCapability {
	FileSystem;
	Network;
	Threading;
	ProcessSpawning;
	DynamicLoading;
}

/**
 * Platform operations
 */
enum PlatformOperation {
	GetProcessId;
	GetMemoryUsage;
	GetCpuUsage;
	SpawnProcess(command:String, args:Array<String>);
}

/**
 * Resource identification
 */
class ResourceIdentifier {
	public final scheme:String;
	public final path:String;

	public function new(scheme:String, path:String) {
		this.scheme = scheme;
		this.path = path;
	}

	public static function file(path:String):ResourceIdentifier {
		return new ResourceIdentifier("file", path);
	}

	public static function http(url:String):ResourceIdentifier {
		return new ResourceIdentifier("http", url);
	}

	public function toString():String {
		return '${scheme}://${path}';
	}
}

/**
 * Pattern for resource matching
 */
class ResourcePattern {
	public final scheme:Null<String>;
	public final pathPattern:String;
	public final recursive:Bool;

	public function new(?scheme:String, pathPattern:String, recursive:Bool = false) {
		this.scheme = scheme;
		this.pathPattern = pathPattern;
		this.recursive = recursive;
	}
}
