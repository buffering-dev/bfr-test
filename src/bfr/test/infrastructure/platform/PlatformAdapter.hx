package bfr.test.infrastructure.platform;

import bfr.async.Promise;
import bfr.test.application.ports.Ports;

/**
 * Platform adapter that provides platform-specific functionality.
 * Implements IPlatformPort for the infrastructure layer.
 */
class PlatformAdapter implements IPlatformPort {
	private var cachedInfo:Null<PlatformInfo>;

	public function new() {}

	public function getPlatformInfo():PlatformInfo {
		if (cachedInfo == null) {
			cachedInfo = detectPlatformInfo();
		}
		return cachedInfo;
	}

	public function executePlatformOperation(operation:PlatformOperation):Promise<Dynamic> {
		return switch (operation) {
			case GetProcessId:
				Promise.resolve(getProcessId());
			case GetMemoryUsage:
				Promise.resolve(getMemoryUsage());
			case GetCpuUsage:
				Promise.resolve(getCpuUsage());
			case SpawnProcess(command, args):
				spawnProcess(command, args);
		};
	}

	public function checkCapabilities():Array<PlatformCapability> {
		var capabilities:Array<PlatformCapability> = [];

		// Always available
		capabilities.push(PlatformCapability.FileSystem);

		#if sys
		capabilities.push(PlatformCapability.ProcessSpawning);
		#end

		#if (js && nodejs)
		capabilities.push(PlatformCapability.Network);
		capabilities.push(PlatformCapability.ProcessSpawning);
		#end

		#if cpp
		capabilities.push(PlatformCapability.Network);
		capabilities.push(PlatformCapability.Threading);
		capabilities.push(PlatformCapability.DynamicLoading);
		#end

		#if java
		capabilities.push(PlatformCapability.Network);
		capabilities.push(PlatformCapability.Threading);
		capabilities.push(PlatformCapability.DynamicLoading);
		#end

		return capabilities;
	}

	private function detectPlatformInfo():PlatformInfo {
		var platformName = detectPlatformName();
		var version = detectPlatformVersion();
		var architecture = detectArchitecture();
		var capabilities = checkCapabilities();

		return new PlatformInfo(platformName, version, architecture, capabilities);
	}

	private function detectPlatformName():String {
		#if js
		return "javascript";
		#elseif cpp
		return "cpp";
		#elseif java
		return "java";
		#elseif python
		return "python";
		#elseif php
		return "php";
		#elseif hl
		return "hashlink";
		#elseif interp
		return "interpreter";
		#elseif neko
		return "neko";
		#else
		return "unknown";
		#end
	}

	private function detectPlatformVersion():String {
		#if js
		#if nodejs
		try {
			return untyped process.version;
		} catch (e:Dynamic) {
			return "unknown";
		}
		#else
		return "browser";
		#end
		#elseif sys
		try {
			return Sys.systemName();
		} catch (e:Dynamic) {
			return "unknown";
		}
		#else
		return "unknown";
		#end
	}

	private function detectArchitecture():String {
		#if js
		#if nodejs
		try {
			return untyped process.arch;
		} catch (e:Dynamic) {
			return "unknown";
		}
		#else
		return "unknown";
		#end
		#elseif cpp
		#if (target.threaded)
		return "threaded";
		#else
		return "single-threaded";
		#end
		#else
		return "unknown";
		#end
	}

	private function getProcessId():String {
		#if js
		#if nodejs
		try {
			return Std.string(untyped process.pid);
		} catch (e:Dynamic) {
			return "unknown";
		}
		#else
		return "browser";
		#end
		#elseif sys
		try {
			// Not directly available in Haxe sys, would need platform-specific code
			return "sys";
		} catch (e:Dynamic) {
			return "unknown";
		}
		#else
		return "unknown";
		#end
	}

	private function getMemoryUsage():Dynamic {
		#if js
		#if nodejs
		try {
			return untyped process.memoryUsage();
		} catch (e:Dynamic) {
			return {heapUsed: 0, heapTotal: 0, external: 0};
		}
		#else
		return {heapUsed: 0, heapTotal: 0, external: 0};
		#end
		#elseif cpp
		try {
			var heapSize = untyped __cpp__("GC_get_heap_size()");
			return {heapUsed: heapSize, heapTotal: heapSize, external: 0};
		} catch (e:Dynamic) {
			return {heapUsed: 0, heapTotal: 0, external: 0};
		}
		#else
		return {heapUsed: 0, heapTotal: 0, external: 0};
		#end
	}

	private function getCpuUsage():Dynamic {
		#if js
		#if nodejs
		try {
			return untyped process.cpuUsage();
		} catch (e:Dynamic) {
			return {user: 0, system: 0};
		}
		#else
		return {user: 0, system: 0};
		#end
		#else
		return {user: 0, system: 0};
		#end
	}

	private function spawnProcess(command:String, args:Array<String>):Promise<Dynamic> {
		var promise = new Promise<Dynamic>();

		#if sys
		try {
			var exitCode = Sys.command(command, args);
			promise.fulfil({exitCode: exitCode});
		} catch (e:Dynamic) {
			promise.fail(e);
		}
		#elseif js
		#if nodejs
		try {
			var childProcess = untyped require('child_process');
			var spawned = childProcess.spawn(command, args);

			spawned.on('close', function(code:Int) {
				promise.fulfil({exitCode: code});
			});

			spawned.on('error', function(error:Dynamic) {
				promise.fail(error);
			});
		} catch (e:Dynamic) {
			promise.fail(e);
		}
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("Process spawning not supported in browser environment", "spawnProcess", "javascript"));
		#end
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("Process spawning not supported on this platform", "spawnProcess", detectPlatformName()));
		#end

		return promise;
	}
}
