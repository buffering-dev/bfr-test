# bfr-test: A Modern Haxe Testing Framework

[![Build Status](https://github.com/buffering-dev/bfr-test/workflows/CI/badge.svg)](https://github.com/buffering-dev/bfr-test/actions)
[![Coverage](https://img.shields.io/codecov/c/github/buffering-dev/bfr-test)](https://codecov.io/gh/buffering-dev/bfr-test)
[![License](https://img.shields.io/github/license/buffering-dev/bfr-test)](LICENSE)

## Problem Statement

Modern software development requires robust, fast, and maintainable testing frameworks. Existing Haxe testing solutions often lack:

- **Clear Architecture**: Tight coupling between test execution, reporting, and platform-specific code
- **Type Safety**: Limited compile-time guarantees for test configuration and assertions
- **Extensibility**: Difficulty adding custom reporters, matchers, or execution strategies
- **Performance**: Poor support for parallel execution and resource management
- **Developer Experience**: Verbose syntax and unclear error messages

**bfr-test** addresses these challenges with a modern, layered architecture that separates concerns, provides type-safe APIs, and delivers excellent performance across all Haxe targets.

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    Interface Layer                          │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────┐ │
│  │   Public API    │  │      CLI        │  │   Macros    │ │
│  └─────────────────┘  └─────────────────┘  └─────────────┘ │
└─────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────┐
│                  Application Layer                          │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │                  Use Cases                              │ │
│  │  • RunTestSuite  • DiscoverTests  • ManageConfig       │ │
│  └─────────────────────────────────────────────────────────┘ │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │                    Ports                                │ │
│  │  • ITestExecution  • IDiscovery  • IReporting          │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────┐
│                    Core Layer                               │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │               Domain Models                             │ │
│  │  • TestResult  • TestConfiguration  • Duration         │ │
│  └─────────────────────────────────────────────────────────┘ │
│  ┌─────────────────────────────────────────────────────────┐ │
│  │               Domain Services                           │ │
│  │  • TestFilter  • ResultAggregator  • ConfigValidator   │ │
│  └─────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────┘
                              │
┌─────────────────────────────────────────────────────────────┐
│               Infrastructure Layer                          │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────┐ │
│  │   Executors     │  │    Reporters    │  │  Platform   │ │
│  └─────────────────┘  └─────────────────┘  └─────────────┘ │
└─────────────────────────────────────────────────────────────┘
```

## Quick Start

### Installation

```bash
haxelib git bfr-test https://github.com/buffering-dev/bfr-test.git
```

### Basic Usage

```haxe
// tests/ExampleTest.hx
import bfr.test.interfaces.BfrTest;

class ExampleTest {
    @Test
    public function shouldAddNumbers():Void {
        var result = Calculator.add(2, 3);
        Assert.equals(5, result);
    }

    @Test
    public function shouldHandleAsync():Promise<Void> {
        return AsyncCalculator.multiply(4, 5)
            .then(result -> {
                Assert.equals(20, result);
            });
    }

    @Test("slow")
    @Timeout(10000)
    public function shouldHandleSlowOperations():Void {
        var result = SlowCalculator.complexOperation();
        Assert.isTrue(result > 0);
    }
}
```

### Running Tests

```haxe
// TestRunner.hx
import bfr.test.interfaces.BfrTest;

class TestRunner {
    public static function main():Void {
        var config = TestConfiguration.forDevelopment()
            .modify()
            .withVerbose(true)
            .withIncludeTags(["fast"])
            .build();

        var runner = BfrTest.createRunner(config);
        runner.addCase(new ExampleTest());
        runner.addReporter(new ConsoleReporter());
        
        runner.run().then(summary -> {
            trace('Tests completed: ${summary.isSuccess() ? "PASSED" : "FAILED"}');
        });
    }
}
```

## Key Features

### 🏗️ **Layered Architecture**
- **Core Domain**: Pure business logic with no external dependencies
- **Application Layer**: Use cases and orchestration
- **Infrastructure**: Platform-specific implementations
- **Interfaces**: Clean public APIs

### 🔒 **Type Safety**
- Compile-time configuration validation
- Strongly-typed test results and evidence
- No `Dynamic` types in public APIs

### ⚡ **Performance**
- Parallel test execution with configurable concurrency
- Memory-efficient result collection
- Async/await support with Promise-based APIs

### 🎯 **Developer Experience**
- Clear, actionable error messages with correlation IDs
- Fluent configuration APIs
- Comprehensive IDE support

### 🔧 **Extensibility**
- Plugin architecture for custom reporters
- Flexible test discovery mechanisms  
- Custom assertion matchers

## Configuration

### Environment-based Configuration

```haxe
// Development
var config = TestConfiguration.forDevelopment();

// CI/CD
var config = TestConfiguration.forContinuousIntegration();

// Custom
var config = TestConfiguration.builder()
    .withTimeout(15000)
    .withParallel(true)
    .withMaxConcurrency(4)
    .withCoverage(CoverageConfiguration.withThreshold(85))
    .withReporting(ReportingConfiguration.json())
    .build();
```

### Environment Variables

```bash
export BFR_TEST_TIMEOUT=30000
export BFR_TEST_VERBOSE=true
export BFR_TEST_PARALLEL=true
export BFR_TEST_TAGS="integration,performance"
export BFR_TEST_COVERAGE=true
```

## Advanced Features

### Custom Assertions

```haxe
class CustomAssertions {
    public static function assertWithinTolerance(expected:Float, actual:Float, tolerance:Float):Void {
        var diff = Math.abs(expected - actual);
        if (diff > tolerance) {
            throw FrameworkError.assertionFailure(expected, actual, "withinTolerance", 
                'Expected ${actual} to be within ${tolerance} of ${expected}');
        }
    }
}
```

### Custom Reporters

```haxe
class SlackReporter implements IReporter {
    public function onTestRunComplete(summary:ExecutionSummary):Promise<Void> {
        var message = summary.isSuccess() ? 
            "✅ All tests passed!" : 
            "❌ ${summary.failedTests} tests failed";
        
        return SlackAPI.sendMessage(message);
    }
}
```

### Performance Monitoring

```haxe
var config = TestConfiguration.builder()
    .withPerformance(PerformanceConfiguration.withBudgets())
    .build();

// Automatically fails tests that exceed memory or time budgets
```

## Platform Support

| Platform | Status | Features |
|----------|---------|----------|
| JavaScript | ✅ Full | Parallel execution, coverage |
| C++ | ✅ Full | All features |
| Java/JVM | ✅ Full | All features |
| Python | ✅ Full | All features |
| PHP | ⚠️ Limited | Sequential only |
| HashLink | ⚠️ Limited | No coverage |
| Neko | ⚠️ Limited | Basic features |

## Performance Benchmarks

| Test Suite Size | Sequential | Parallel (4 cores) | Memory Usage |
|----------------|------------|-------------------|--------------|
| 100 tests | 2.3s | 0.8s | 45MB |
| 1,000 tests | 23s | 7.2s | 180MB |
| 10,000 tests | 4m 12s | 1m 18s | 850MB |

## Glossary

- **Test Specification**: Complete definition of a test including metadata and implementation
- **Test Evidence**: Data collected during test execution (assertions, logs, benchmarks)
- **Test Configuration**: Immutable settings that control test execution behavior
- **Execution Context**: Platform and environment information for test runs
- **Test Port**: Interface defining contracts for test framework operations

## Support Matrix

### Haxe Versions
- ✅ Haxe 4.2+
- ⚠️ Haxe 4.1 (limited features)
- ❌ Haxe 4.0 and below

### Required Dependencies
- `bfr-async` for Promise-based APIs
- Standard library only (no external dependencies)

## Migration Guide

### From bfr-test 0.x

```haxe
// Old API
var runner = new TestRunner();
runner.add(TestClass);

// New API  
var config = TestConfiguration.defaults();
var runner = BfrTest.createRunner(config);
runner.addCase(new TestClass());
```

### From Other Frameworks

See our [migration guide](docs/migration.md) for detailed instructions on migrating from:
- haxe-unit
- munit
- buddy
- tink_unittest

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for development setup, coding standards, and contribution guidelines.

## License

MIT License - see [LICENSE](LICENSE) for details.

## Community

- [GitHub Discussions](https://github.com/buffering-dev/bfr-test/discussions)
- [Discord Server](https://discord.gg/bfr-test)
- [Stack Overflow](https://stackoverflow.com/questions/tagged/bfr-test)
