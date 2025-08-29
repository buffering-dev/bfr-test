package bfr.test.infrastructure.resources;

import bfr.async.Promise;
import bfr.test.application.ports.Ports;

/**
 * Resource adapter for file system and network operations.
 * Implements IResourcePort for the infrastructure layer.
 */
class ResourceAdapter implements IResourcePort {
	public function new() {}

	public function readResource(resource:ResourceIdentifier):Promise<String> {
		return switch (resource.scheme) {
			case "file":
				readFile(resource.path);
			case "http" | "https":
				readUrl(resource.path);
			case _:
				Promise.reject(new bfr.test.core.errors.InfrastructureError('Unsupported resource scheme: ${resource.scheme}', "readResource",
					"ResourceAdapter"));
		};
	}

	public function writeResource(resource:ResourceIdentifier, content:String):Promise<Void> {
		return switch (resource.scheme) {
			case "file":
				writeFile(resource.path, content);
			case _:
				Promise.reject(new bfr.test.core.errors.InfrastructureError('Writing not supported for scheme: ${resource.scheme}', "writeResource",
					"ResourceAdapter"));
		};
	}

	public function resourceExists(resource:ResourceIdentifier):Promise<Bool> {
		return switch (resource.scheme) {
			case "file":
				Promise.resolve(fileExists(resource.path));
			case _:
				Promise.resolve(false);
		};
	}

	public function listResources(pattern:ResourcePattern):Promise<Array<ResourceIdentifier>> {
		return switch (pattern.scheme) {
			case "file" | null:
				listFiles(pattern.pathPattern, pattern.recursive);
			case _:
				Promise.resolve([]);
		};
	}

	private function readFile(path:String):Promise<String> {
		var promise = new Promise<String>();

		#if sys
		try {
			var content = sys.io.File.getContent(path);
			promise.fulfil(content);
		} catch (e:Dynamic) {
			promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to read file: ${path}', "readFile", "file-system", false, e));
		}
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("File system access not available on this platform", "readFile", "file-system"));
		#end

		return promise;
	}

	private function writeFile(path:String, content:String):Promise<Void> {
		var promise = new Promise<Void>();

		#if sys
		try {
			// Ensure directory exists
			var dir = haxe.io.Path.directory(path);
			if (dir.length > 0 && !sys.FileSystem.exists(dir)) {
				sys.FileSystem.createDirectory(dir);
			}

			sys.io.File.saveContent(path, content);
			promise.fulfil(null);
		} catch (e:Dynamic) {
			promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to write file: ${path}', "writeFile", "file-system", false, e));
		}
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("File system access not available on this platform", "writeFile", "file-system"));
		#end

		return promise;
	}

	private function readUrl(url:String):Promise<String> {
		var promise = new Promise<String>();

		#if js
		#if nodejs
		try {
			var https = untyped require('https');
			var http = untyped require('http');
			var client = url.indexOf('https:') == 0 ? https : http;

			client.get(url, function(response:Dynamic) {
				var data = '';
				response.on('data', function(chunk:String) {
					data += chunk;
				});
				response.on('end', function() {
					promise.fulfil(data);
				});
			}).on('error', function(error:Dynamic) {
				promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to fetch URL: ${url}', "readUrl", "network", true, error));
			});
		} catch (e:Dynamic) {
			promise.fail(e);
		}
		#else
		// Browser fetch API
		try {
			var fetchPromise:Dynamic = untyped fetch(url);
			fetchPromise.then(function(response:Dynamic) {
				return response.text();
			}).then(function(text:String) {
				promise.fulfil(text);
			}).
				catch (function(error:Dynamic) {
					promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to fetch URL: ${url}', "readUrl", "network", true, error));
				})
			;
		} catch (e:Dynamic) {
			promise.fail(e);
		}
		#end
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("Network access not implemented for this platform", "readUrl", "network"));
		#end

		return promise;
	}

	private function fileExists(path:String):Bool {
		#if sys
		try {
			return sys.FileSystem.exists(path);
		} catch (e:Dynamic) {
			return false;
		}
		#else
		return false;
		#end
	}

	private function listFiles(pathPattern:String, recursive:Bool):Promise<Array<ResourceIdentifier>> {
		var promise = new Promise<Array<ResourceIdentifier>>();

		#if sys
		try {
			var files:Array<ResourceIdentifier> = [];
			var directory = haxe.io.Path.directory(pathPattern);
			var pattern = haxe.io.Path.withoutDirectory(pathPattern);

			if (directory.length == 0) {
				directory = ".";
			}

			if (sys.FileSystem.exists(directory) && sys.FileSystem.isDirectory(directory)) {
				collectFiles(directory, pattern, recursive, files);
			}

			promise.fulfil(files);
		} catch (e:Dynamic) {
			promise.fail(new bfr.test.core.errors.InfrastructureError('Failed to list files: ${pathPattern}', "listFiles", "file-system", false, e));
		}
		#else
		promise.fail(new bfr.test.core.errors.InfrastructureError("File system access not available on this platform", "listFiles", "file-system"));
		#end

		return promise;
	}

	#if sys
	private function collectFiles(directory:String, pattern:String, recursive:Bool, files:Array<ResourceIdentifier>):Void {
		try {
			var entries = sys.FileSystem.readDirectory(directory);
			var patternRegex = new EReg(pattern.split("*").join(".*"), "i");

			for (entry in entries) {
				var fullPath = haxe.io.Path.join([directory, entry]);

				if (sys.FileSystem.isDirectory(fullPath)) {
					if (recursive) {
						collectFiles(fullPath, pattern, recursive, files);
					}
				} else {
					if (patternRegex.match(entry)) {
						files.push(ResourceIdentifier.file(fullPath));
					}
				}
			}
		} catch (e:Dynamic) {
			// Ignore directory access errors and continue
		}
	}
	#end
}
