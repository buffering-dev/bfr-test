package bfr.test;

/**
 * Coverage information for a test
 */
class TestCoverage {
	public final statementsTotal:Int;
	public final statementsCovered:Int;
	public final branchesTotal:Int;
	public final branchesCovered:Int;
	public final functionsTotal:Int;
	public final functionsCovered:Int;

	public function new(statementsTotal:Int = 0, statementsCovered:Int = 0, branchesTotal:Int = 0, branchesCovered:Int = 0, functionsTotal:Int = 0,
			functionsCovered:Int = 0) {
		this.statementsTotal = statementsTotal;
		this.statementsCovered = statementsCovered;
		this.branchesTotal = branchesTotal;
		this.branchesCovered = branchesCovered;
		this.functionsTotal = functionsTotal;
		this.functionsCovered = functionsCovered;
	}

	public function getStatementPercentage():Float {
		return statementsTotal > 0 ? (statementsCovered / statementsTotal) * 100 : 0;
	}

	public function getBranchPercentage():Float {
		return branchesTotal > 0 ? (branchesCovered / branchesTotal) * 100 : 0;
	}

	public function getFunctionPercentage():Float {
		return functionsTotal > 0 ? (functionsCovered / functionsTotal) * 100 : 0;
	}

	public function toJson():Dynamic {
		return {
			statements: {
				total: statementsTotal,
				covered: statementsCovered,
				percentage: getStatementPercentage()
			},
			branches: {
				total: branchesTotal,
				covered: branchesCovered,
				percentage: getBranchPercentage()
			},
			functions: {
				total: functionsTotal,
				covered: functionsCovered,
				percentage: getFunctionPercentage()
			}
		};
	}
}
