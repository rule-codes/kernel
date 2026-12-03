#if canImport(Foundation) && !os(Windows)
    import Foundation

    extension `Kernel.Lock.Integration Tests`.`Kernel.Lock Integration` {

        static let helperName = "_Lock Test Process"

        static var helperPath: Swift.String {
            let fileManager = FileManager.default
            for directory in productDirectories {
                let candidate = directory.appendingPathComponent(helperName)
                if fileManager.isExecutableFile(atPath: candidate.path) { return candidate.path }
            }
            return packageRoot.appendingPathComponent(helperName).path
        }

        static var packageRoot: URL {
            URL(fileURLWithPath: #filePath)
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
        }

        static var productDirectories: [URL] {
            let arguments = ProcessInfo.processInfo.arguments
            let bundlePaths =
                Bundle.allBundles.map(\.bundleURL.path)
                + arguments.indices.dropLast().filter { arguments[$0] == "--test-bundle-path" }.map { arguments[$0 + 1] }
                + arguments.prefix(1)
            var directories: [URL] = bundlePaths.map { path in
                let components = URL(fileURLWithPath: path).pathComponents
                let bundle = components.lastIndex { $0.hasSuffix(".xctest") }
                let directory = bundle.map { components[..<$0] } ?? components.dropLast()
                return URL(fileURLWithPath: NSString.path(withComponents: Array(directory)))
            }
            if let builtProductsDirectory = ProcessInfo.processInfo.environment[
                "BUILT_PRODUCTS_DIR"
            ] {
                directories.append(URL(fileURLWithPath: builtProductsDirectory))
            }
            let buildRoot = packageRoot.appendingPathComponent(".build")
            for configuration in ["Debug", "Release"] {
                directories.append(
                    buildRoot
                        .appendingPathComponent("out")
                        .appendingPathComponent("Products")
                        .appendingPathComponent(configuration)
                )
            }
            for configuration in ["debug", "release"] {
                directories.append(buildRoot.appendingPathComponent(configuration))
            }
            var contents: [URL] = []
            do {
                contents = try FileManager.default.contentsOfDirectory(
                    at: buildRoot,
                    includingPropertiesForKeys: nil
                )
            } catch {
                // No build directory: the other candidates stand.
            }
            for triple in contents {
                for configuration in ["debug", "release"] {
                    directories.append(triple.appendingPathComponent(configuration))
                }
            }
            return directories
        }

        struct HelperLaunchFailure: Swift.Error {
            let path: Swift.String
        }

        static func runHelper(
            _ arguments: [Swift.String]
        ) throws(HelperLaunchFailure) -> (status: Int32, output: Swift.String) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: helperPath)
            process.arguments = arguments
            let pipe = Pipe()
            process.standardOutput = pipe
            do {
                try process.run()
            } catch {
                throw HelperLaunchFailure(path: helperPath)
            }
            process.waitUntilExit()
            let outputData = pipe.fileHandleForReading.readDataToEndOfFile()
            return (process.terminationStatus, Swift.String(data: outputData, encoding: .utf8) ?? "")
        }
    }
#endif
