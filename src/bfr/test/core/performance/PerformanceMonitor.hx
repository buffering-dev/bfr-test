package bfr.test.core.performance;

import bfr.test.core.domain.TestResult.Duration;
import bfr.test.core.errors.DomainError;

/**
 * Performance monitoring and budgeting for test execution.
 * Tracks resource usage and enforces performance budgets.
 */
class PerformanceMonitor {
	final budgets:PerformanceBudgets;
	final measurements:Array<PerformanceMeasurement>;
	final startTime:Float;

	public function new(budgets:PerformanceBudgets) {
		this.budgets = budgets;
		this.measurements = [];
		this.startTime = getTimestamp();
	}

	/**
	 * Start measuring a specific operation
	 */
	public function startMeasurement(operationName:String):MeasurementHandle {
		var measurement = new PerformanceMeasurement(operationName, getTimestamp());
		measurements.push(measurement);
		return new MeasurementHandle(measurement);
	}

	/**
	 * Check if any budgets have been exceeded
	 */
	public function checkBudgets():Array<BudgetViolation> {
		var violations:Array<BudgetViolation> = [];

		// Check overall execution time
		var totalDuration = getTimestamp() - startTime;
		if (budgets.maxExecutionTimeMs > 0 && totalDuration > budgets.maxExecutionTimeMs) {
			violations.push(new BudgetViolation(BudgetType.ExecutionTime, budgets.maxExecutionTimeMs, totalDuration, "Total execution time exceeded budget"));
		}

		// Check memory usage if available
		var memoryUsageMB = getCurrentMemoryUsageMB();
		if (memoryUsageMB > 0 && budgets.maxMemoryMB > 0 && memoryUsageMB > budgets.maxMemoryMB) {
			violations.push(new BudgetViolation(BudgetType.Memory, budgets.maxMemoryMB, memoryUsageMB, "Memory usage exceeded budget"));
		}

		// Check individual operation budgets
		for (measurement in measurements) {
			if (measurement.isCompleted()) {
				var operationBudget = budgets.getOperationBudget(measurement.operationName);
				if (operationBudget > 0 && measurement.getDurationMs() > operationBudget) {
					violations.push(new BudgetViolation(BudgetType.Operation, operationBudget, measurement.getDurationMs(),
						'Operation "${measurement.operationName}" exceeded budget'));
				}
			}
		}

		return violations;
	}

	/**
	 * Get performance summary for reporting
	 */
	public function getSummary():PerformanceSummary {
		var totalDuration = getTimestamp() - startTime;
		var memoryUsage = getCurrentMemoryUsageMB();
		var operationSummaries = measurements.map(m -> m.getSummary());

		return new PerformanceSummary(new Duration(totalDuration), memoryUsage, operationSummaries, checkBudgets());
	}

	private function getTimestamp():Float {
		return haxe.Timer.stamp() * 1000;
	}

	private function getCurrentMemoryUsageMB():Float {
		#if cpp
		try {
			return untyped __cpp__("GC_get_heap_size()") / (1024 * 1024);
		} catch (e:Dynamic) {
			return 0;
		}
		#elseif js
		try {
			// Node.js only
			return untyped process.memoryUsage().heapUsed / (1024 * 1024);
		} catch (e:Dynamic) {
			return 0;
		}
		#else
		return 0; // Not available on this platform
		#end
	}
}

/**
 * Handle for tracking a specific measurement
 */
class MeasurementHandle {
	final measurement:PerformanceMeasurement;

	public function new(measurement:PerformanceMeasurement) {
		this.measurement = measurement;
	}

	/**
	 * Stop the measurement and record end time
	 */
	public function stop():Duration {
		measurement.stop();
		return new Duration(measurement.getDurationMs());
	}

	/**
	 * Add metadata to the measurement
	 */
	public function addMetadata(key:String, value:Dynamic):MeasurementHandle {
		measurement.addMetadata(key, value);
		return this;
	}
}

/**
 * Individual performance measurement
 */
class PerformanceMeasurement {
	public final operationName:String;
	public final startTime:Float;

	private var endTime:Null<Float>;
	private final metadata:Map<String, Dynamic>;

	public function new(operationName:String, startTime:Float) {
		this.operationName = operationName;
		this.startTime = startTime;
		this.metadata = new Map();
	}

	public function stop():Void {
		if (endTime == null) {
			endTime = haxe.Timer.stamp() * 1000;
		}
	}

	public function isCompleted():Bool {
		return endTime != null;
	}

	public function getDurationMs():Float {
		return (endTime != null ? endTime : haxe.Timer.stamp() * 1000) - startTime;
	}

	public function addMetadata(key:String, value:Dynamic):Void {
		metadata.set(key, value);
	}

	public function getSummary():OperationSummary {
		return new OperationSummary(operationName, new Duration(getDurationMs()), isCompleted(), metadata.copy());
	}
}

/**
 * Performance budgets for different aspects of execution
 */
class PerformanceBudgets {
	public final maxExecutionTimeMs:Float;
	public final maxMemoryMB:Float;
	public final operationBudgets:Map<String, Float>;

	public function new(maxExecutionTimeMs:Float = 0, maxMemoryMB:Float = 0, ?operationBudgets:Map<String, Float>) {
		this.maxExecutionTimeMs = maxExecutionTimeMs;
		this.maxMemoryMB = maxMemoryMB;
		this.operationBudgets = operationBudgets != null ? operationBudgets : new Map();
	}

	/**
	 * Create performance budgets suitable for CI environments
	 */
	public static function forContinuousIntegration():PerformanceBudgets {
		var budgets = new PerformanceBudgets(30000, 500); // 30s, 500MB
		budgets.operationBudgets.set("test_discovery", 5000);
		budgets.operationBudgets.set("test_execution", 15000);
		budgets.operationBudgets.set("report_generation", 3000);
		return budgets;
	}

	/**
	 * Create lenient performance budgets for development
	 */
	public static function forDevelopment():PerformanceBudgets {
		return new PerformanceBudgets(0, 0); // No limits
	}

	public function getOperationBudget(operationName:String):Float {
		return operationBudgets.exists(operationName) ? operationBudgets.get(operationName) : 0;
	}

	public function setOperationBudget(operationName:String, budgetMs:Float):Void {
		if (budgetMs < 0) {
			throw DomainError.invalidConfiguration("operationBudget", budgetMs, [">= 0"]);
		}
		operationBudgets.set(operationName, budgetMs);
	}
}

/**
 * A budget violation that occurred during execution
 */
class BudgetViolation {
	public final type:BudgetType;
	public final budgetValue:Float;
	public final actualValue:Float;
	public final description:String;
	public final timestamp:Float;

	public function new(type:BudgetType, budgetValue:Float, actualValue:Float, description:String) {
		this.type = type;
		this.budgetValue = budgetValue;
		this.actualValue = actualValue;
		this.description = description;
		this.timestamp = haxe.Timer.stamp() * 1000;
	}

	public function getExcessPercentage():Float {
		return budgetValue > 0 ? ((actualValue - budgetValue) / budgetValue) * 100 : 0;
	}

	public function toString():String {
		var excess = getExcessPercentage();
		return '${description} (${Math.round(excess * 10) / 10}% over budget)';
	}
}

/**
 * Types of performance budgets
 */
enum BudgetType {
	ExecutionTime;
	Memory;
	Operation;
}

/**
 * Summary of performance data for a complete test run
 */
class PerformanceSummary {
	public final totalDuration:Duration;
	public final peakMemoryMB:Float;
	public final operationSummaries:Array<OperationSummary>;
	public final budgetViolations:Array<BudgetViolation>;

	public function new(totalDuration:Duration, peakMemoryMB:Float, operationSummaries:Array<OperationSummary>, budgetViolations:Array<BudgetViolation>) {
		this.totalDuration = totalDuration;
		this.peakMemoryMB = peakMemoryMB;
		this.operationSummaries = operationSummaries;
		this.budgetViolations = budgetViolations;
	}

	public function hasViolations():Bool {
		return budgetViolations.length > 0;
	}

	public function getCriticalViolations():Array<BudgetViolation> {
		return budgetViolations.filter(v -> v.getExcessPercentage() > 50);
	}

	public function getSlowestOperations(limit:Int = 5):Array<OperationSummary> {
		var sorted = operationSummaries.copy();
		sorted.sort((a, b) -> {
			return a.duration.milliseconds > b.duration.milliseconds ? -1 : 1;
		});
		return sorted.slice(0, limit);
	}
}

/**
 * Summary of a single operation's performance
 */
class OperationSummary {
	public final operationName:String;
	public final duration:Duration;
	public final completed:Bool;
	public final metadata:Map<String, Dynamic>;

	public function new(operationName:String, duration:Duration, completed:Bool, metadata:Map<String, Dynamic>) {
		this.operationName = operationName;
		this.duration = duration;
		this.completed = completed;
		this.metadata = metadata;
	}

	public function toString():String {
		var status = completed ? "completed" : "incomplete";
		return '${operationName}: ${duration} (${status})';
	}
}
