package bfr.test.macros;

#if macro
import bfr.test.annotations.TestInfo;
import haxe.macro.Context;
import haxe.macro.Expr;
import haxe.macro.Type;
#end

/**
	Compile-time macros for test discovery and registration.
 */
class TestMacros {
	/**
		Get test methods from a test instance at runtime.
		This uses reflection to find methods with @Test metadata.
	 */
	public static function getTestMethods(testInstance:Dynamic):Array<bfr.test.annotations.TestInfo> {
		var tests:Array<bfr.test.annotations.TestInfo> = [];
		var instanceClass = Type.getClass(testInstance);

		if (instanceClass == null) {
			return tests;
		}

		// Get all fields from the class
		var fieldNames = Type.getInstanceFields(instanceClass);

		for (fieldName in fieldNames) {
			// Check if this is a test method by convention or metadata
			if (isTestMethodName(fieldName)) {
				var testInfo = new bfr.test.annotations.TestInfo(fieldName, false, // isAsync - could be enhanced to check metadata
					5000.0, // timeout
					[], // tags
					[], // dependencies
					[], // testCases
					false, // isPropertyTest
					false, // skip
					"" // skipReason
				);
				tests.push(testInfo);
			}
		}

		return tests;
	}

	static function isTestMethodName(name:String):Bool {
		// Check naming convention: starts with 'test' or 'spec'
		return name.substr(0, 4) == 'test' || name.substr(0, 4) == 'spec';
	}

	#if macro
	/**
		Generate a complete test registration function at compile time.
	 */
	public static macro function buildTestRegistration(?packagePath:String):Expr {
		if (packagePath == null) {
			packagePath = "tests";
		}

		var testClasses = findTestClasses(packagePath);
		var registrationExprs:Array<Expr> = [];

		for (testClass in testClasses) {
			try {
				var classType = Context.getType(testClass);
				var testMethods = extractTestMethods(classType);

				if (testMethods.length > 0) {
					var className = testClass.split('.').pop();
					var classExpr = Context.parse(testClass, Context.currentPos());

					var testInfoExprs = testMethods.map(info -> createTestInfoExpr(info));

					registrationExprs.push(macro {
						var instance = new $classExpr();
						var tests = $a{testInfoExprs};
						var suite = new bfr.test.runner.TestRunner.TestSuite($v{className}, instance, tests);
						runner.addTestSuite(suite);
					});
				}
			} catch (e:Dynamic) {
				Context.warning('Failed to process test class $testClass: $e', Context.currentPos());
			}
		}

		return macro function(runner:bfr.test.runner.TestRunner):Void {
			$b{registrationExprs};
		};
	}

	/**
		Generate test discovery code for a single class.
	 */
	public static macro function registerTestClass(classExpr:Expr):Expr {
		var classType = Context.typeof(classExpr);
		var testMethods = extractTestMethods(classType);

		if (testMethods.length == 0) {
			return macro null;
		}

		var testInfoExprs = testMethods.map(info -> createTestInfoExpr(info));

		return macro {
			var tests = $a{testInfoExprs};
			var suite = new bfr.test.runner.TestRunner.TestSuite($v{getClassName(classType)}, $classExpr, tests);
			suite;
		};
	}

	static function findTestClasses(packagePath:String):Array<String> {
		var classes:Array<String> = [];

		// Get all locally defined modules first
		try {
			var allTypes = Context.getLocalModule();
			for (moduleName in allTypes) {
				// Check if module belongs to the target package
				if (moduleName.startsWith(packagePath + ".") || moduleName == packagePath) {
					try {
						var moduleType = Context.getType(moduleName);
						switch (moduleType) {
							case TInst(t, _):
								var classType = t.get();
								if (isTestClass(classType)) {
									classes.push(moduleName);
								}
							case _:
						}
					} catch (e:Dynamic) {
						// Couldn't load this module, skip it
					}
				}
			}
		} catch (e:Dynamic) {
			// Can't get local modules
		}

		// Fallback: try to find classes by naming convention if we didn't find any
		if (classes.length == 0) {
			var commonTestClasses = [
				packagePath + ".ExampleTest",
				packagePath + ".AssertionTest",
				packagePath + ".TestMain",
				packagePath + ".bfr.test.reporters.ConsoleReporterTest",
				packagePath + ".bfr.test.reporters.JsonStreamReporterTest",
				packagePath + ".bfr.test.reporters.TravisReporterTest",
				packagePath + ".bfr.test.reporters.GitHubReporterTest"
			];

			for (testClass in commonTestClasses) {
				try {
					var classType = Context.getType(testClass);
					switch (classType) {
						case TInst(t, _):
							var ct = t.get();
							if (isTestClass(ct)) {
								classes.push(testClass);
							}
						case _:
					}
				} catch (e:Dynamic) {
					// Class doesn't exist, skip
				}
			}
		}

		return classes;
	}

	static function isTestClass(classType:ClassType):Bool {
		// Check if class has test methods
		for (field in classType.fields.get()) {
			if (isTestMethod(field)) {
				return true;
			}
		}

		// Check by naming convention
		var name = classType.name;
		return name.indexOf('Test') >= 0 || name.indexOf('Spec') >= 0;
	}

	static function extractTestMethods(type:Type):Array<TestInfo> {
		var methods:Array<TestInfo> = [];

		switch (type) {
			case TInst(t, _):
				var classType = t.get();
				for (field in classType.fields.get()) {
					if (isTestMethod(field)) {
						var testInfo = createTestInfo(field);
						methods.push(testInfo);
					}
				}
			case _:
		}

		return methods;
	}

	static function isTestMethod(field:ClassField):Bool {
		// Check metadata
		for (meta in field.meta.get()) {
			switch (meta.name) {
				case ":Test" | ":AsyncTest" | ":PropertyTest":
					return true;
				case _:
			}
		}

		// Check naming convention
		var name = field.name;
		return name.substr(0, 4) == 'test' || name.substr(0, 4) == 'spec';
	}

	static function createTestInfo(field:ClassField):TestInfo {
		var isAsync = false;
		var timeout = 5000.0;
		var tags:Array<String> = [];
		var dependencies:Array<String> = [];
		var testCases:Array<Dynamic> = [];
		var isPropertyTest = false;
		var skip = false;
		var skipReason = "";

		// Extract metadata
		for (meta in field.meta.get()) {
			switch (meta.name) {
				case ":AsyncTest":
					isAsync = true;
					if (meta.params.length > 0) {
						switch (meta.params[0].expr) {
							case EConst(CInt(v)): timeout = Std.parseFloat(v);
							case EConst(CFloat(v)): timeout = Std.parseFloat(v);
							case _:
						}
					}

				case ":Test":
					// Regular test

				case ":PropertyTest":
					isPropertyTest = true;

				case ":Timeout":
					if (meta.params.length > 0) {
						switch (meta.params[0].expr) {
							case EConst(CInt(v)): timeout = Std.parseFloat(v);
							case EConst(CFloat(v)): timeout = Std.parseFloat(v);
							case _:
						}
					}

				case ":Tag":
					for (param in meta.params) {
						switch (param.expr) {
							case EConst(CString(s)): tags.push(s);
							case EConst(CIdent(s)): tags.push(s);
							case _:
						}
					}

				case ":Depends":
					for (param in meta.params) {
						switch (param.expr) {
							case EConst(CString(s)): dependencies.push(s);
							case EConst(CIdent(s)): dependencies.push(s);
							case _:
						}
					}

				case ":Skip":
					skip = true;
					if (meta.params.length > 0) {
						switch (meta.params[0].expr) {
							case EConst(CString(s)): skipReason = s;
							case _:
						}
					}

				case ":TestCase":
					// Extract test case data
					for (param in meta.params) {
						testCases.push(param);
					}

				case _:
			}
		}

		return new TestInfo(field.name, isAsync, timeout, tags, dependencies, testCases, isPropertyTest, skip, skipReason);
	}

	static function createTestInfoExpr(info:TestInfo):Expr {
		var tagsExpr = macro $a{info.tags.map(t -> macro $v{t})};
		var depsExpr = macro $a{info.dependencies.map(d -> macro $v{d})};
		var casesExpr = macro [];

		return macro new bfr.test.annotations.TestInfo($v{info.methodName}, $v{info.isAsync}, $v{info.timeout}, $tagsExpr, $depsExpr, $casesExpr,
			$v{info.isPropertyTest}, $v{info.skip}, $v{info.skipReason});
	}

	static function getClassName(type:Type):String {
		return switch (type) {
			case TInst(t, _): t.get().name;
			case _: "Unknown";
		};
	}
	#end
}
