#if canImport(Foundation) && !os(Windows)
    import Foundation
    import Kernel_Signal
    import Testing

    @Suite(.serialized)
    struct `POSIX.Kernel.Signal.Termination Tests` {

        @Test
        func `SIGTERM ends the wait and the process exits with 0`() throws {
            let result = try Self.run("wait") { $0.terminate() }
            #expect(result.status == 0)
            #expect(result.output.contains("returned \(SIGTERM)"))
        }

        @Test
        func `SIGINT ends the wait and the process exits with 0`() throws {
            let result = try Self.run("wait") { $0.interrupt() }
            #expect(result.status == 0)
            #expect(result.output.contains("returned \(SIGINT)"))
        }

        @Test
        func `a cancelled wait returns without a signal`() throws {
            let result = try Self.run("cancel") { _ in }
            #expect(result.status == 0)
            #expect(result.output.contains("returned none"))
        }

        @Test(arguments: ["each", "overlap", "coalesce", "restore", "cancel-waiting", "uncatchable", "refused", "no-descriptor", "no-thread"])
        func `a child that sends itself signals sees its streams hold`(_ mode: String) throws {
            let result = try Self.run(mode) { _ in }
            #expect(result.status == 0, "\(result.output)")
        }
    }

    extension `POSIX.Kernel.Signal.Termination Tests` {

        struct Failure: Swift.Error {
            let reason: String
        }

        static let helperName = "_Signal Test Process"

        final class Marker {}

        static var helperPath: String {
            let candidates =
                [Bundle(for: Marker.self).bundleURL]
                + Bundle.allBundles.map(\.bundleURL)
                + [URL(fileURLWithPath: CommandLine.arguments[0])]
            for candidate in candidates {
                var directory = candidate.deletingLastPathComponent()
                for _ in 0..<4 {
                    let path = directory.appendingPathComponent(helperName).path
                    if FileManager.default.isExecutableFile(atPath: path) { return path }
                    directory = directory.deletingLastPathComponent()
                }
            }
            return helperName
        }

        static func run(
            _ mode: String,
            signal: (Process) -> Void
        ) throws(Failure) -> (status: Int32, output: String) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: helperPath)
            process.arguments = [mode]
            let pipe = Pipe()
            process.standardOutput = pipe
            do {
                try process.run()
            } catch {
                throw Failure(reason: "the child did not start at \(helperPath)")
            }
            let reader = pipe.fileHandleForReading
            var output = ""
            if mode == "wait" {
                while !output.contains("ready\n") {
                    let data = reader.availableData
                    guard !data.isEmpty else { throw Failure(reason: "the child exited before it was ready: \(output)") }
                    output += String(decoding: data, as: UTF8.self)
                }
                signal(process)
            }
            output += String(decoding: reader.readDataToEndOfFile(), as: UTF8.self)
            process.waitUntilExit()
            guard process.terminationReason == .exit else {
                throw Failure(reason: "the child ended by a signal: \(output)")
            }
            return (process.terminationStatus, output)
        }
    }
#endif
