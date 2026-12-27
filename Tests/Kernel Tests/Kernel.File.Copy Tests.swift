import Kernel_Test_Support
import String_Standard_Library_Integration
import Testing

@testable import Kernel
@testable import Kernel_File

enum `Kernel.File.Copy Tests` {}

extension `Kernel.File.Copy Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

#if !os(Windows)

    extension `Kernel.File.Copy Tests`.Test.`Edge Case` {
        @Test func `Path scope rejects a target string containing an interior NUL byte`() {
            let targetWithNUL = "/tmp/before\0after"

            #expect(throws: (any Swift.Error).self) {
                try Path.scope(targetWithNUL) { (_: borrowing Path.Borrowed) in }
            }
        }
    }

    extension `Kernel.File.Copy Tests`.Test.Unit {
        @Test(.timeLimit(.minutes(1)))
        func `copying a symlink with followSymlinks false recreates the link at the destination`()
            throws
        {
            let target = Kernel.Temporary.path(prefix: "kernel-copy-symlink-target")
            let source = Kernel.Temporary.path(prefix: "kernel-copy-symlink-src")
            let destination = Kernel.Temporary.path(prefix: "kernel-copy-symlink-dst")

            try Path.scope(target, source) { targetPath, sourcePath in
                try Kernel.Link.Symbolic.create(target: targetPath, at: sourcePath)
            }
            defer { Kernel.Temporary.remove(source) }

            try Path.scope(source, destination) { sourcePath, destinationPath in
                try Kernel.File.Copy.copy(
                    from: sourcePath,
                    to: destinationPath,
                    options: .init(overwrite: false, attributes: false, followSymlinks: false)
                )
            }
            defer { Kernel.Temporary.remove(destination) }

            let readBackTarget = try Path.scope(destination) { destinationPath in
                Swift.String(try Kernel.Link.Symbolic.target(at: destinationPath))
            }

            #expect(readBackTarget == target)
        }

        @Test(.timeLimit(.minutes(1)))
        func
            `copying a symlink to a destination whose parent does not exist throws instead of silently succeeding`()
            throws
        {
            let target = Kernel.Temporary.path(prefix: "kernel-copy-symlink-target")
            let source = Kernel.Temporary.path(prefix: "kernel-copy-symlink-src")
            let destination =
                Kernel.Temporary.directory
                + "/kernel-copy-symlink-missing-parent-\(Int.random(in: 0..<Int.max))/dst"

            try Path.scope(target, source) { targetPath, sourcePath in
                try Kernel.Link.Symbolic.create(target: targetPath, at: sourcePath)
            }
            defer { Kernel.Temporary.remove(source) }

            typealias E = Path.String.Error<Kernel.File.Copy.Error>

            expect(
                thrown: { (error: E) in
                    #expect(error.body != nil)
                },
                from: { () throws(E) in
                    try Path.scope(source, destination) {
                        sourcePath,
                        destinationPath throws(Kernel.File.Copy.Error) in
                        try Kernel.File.Copy.copy(
                            from: sourcePath,
                            to: destinationPath,
                            options: .init(
                                overwrite: false,
                                attributes: false,
                                followSymlinks: false
                            )
                        )
                    }
                }
            )

            let destinationExists =
                Kernel.Temporary.exists(destination)
            #expect(!destinationExists)
        }
    }

#endif
#if !os(Windows)

    extension `Kernel.File.Copy Tests`.Test.Unit {
        @Test(.timeLimit(.minutes(1)))
        func `copying a file gives the destination its size and permissions`() throws {
            let source = Kernel.Temporary.path(prefix: "kernel-copy-file-src")
            let destination = Kernel.Temporary.path(prefix: "kernel-copy-file-dst")
            defer {
                Kernel.Temporary.remove(source)
                Kernel.Temporary.remove(destination)
            }

            try Path.scope(source, destination) { sourcePath, destinationPath in
                do {
                    let fd = try Kernel.File.Open.open(path: sourcePath, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
                    let handle = Kernel.File.Handle(descriptor: fd, mode: .buffered, requirements: .unknown(reason: .platformUnsupported))
                    let text: [Byte] = [1, 2, 3].map { Byte(UInt8($0)) }
                    try handle.write(all: text.span)
                    try handle.close()
                }
                try Kernel.File.Copy.copy(from: sourcePath, to: destinationPath)

                let original = try Kernel.File.Stats.get(path: sourcePath)
                let copy = try Kernel.File.Stats.get(path: destinationPath)
                #expect(copy.size == original.size)
                #expect(copy.permissions == original.permissions)
            }
        }

        @Test
        func `each copy error names itself and answers only its own question`() {
            let errors: [Kernel.File.Copy.Error] = [.sourceNotFound, .destinationExists, .isDirectory, .permissionDenied]
            #expect(errors.map(\.description) == ["source not found", "destination already exists", "is a directory", "permission denied"])
            #expect(errors.map(\.isSourceNotFound) == [true, false, false, false])
            #expect(errors.map(\.isDestinationExists) == [false, true, false, false])
            #expect(errors.map(\.isDirectory) == [false, false, true, false])
            #expect(errors.map(\.isPermissionDenied) == [false, false, false, true])
        }
    }

#endif
#if !os(Windows)

    extension `Kernel.File.Copy Tests`.Test {

        static func failure(_ body: () throws -> Void) -> Kernel.File.Copy.Error? {
            do {
                try body()
                return nil
            } catch let error as Path.String.Error<Kernel.File.Copy.Error> {
                return error.body
            } catch {
                return error as? Kernel.File.Copy.Error
            }
        }

        static func copy(
            _ source: Swift.String,
            _ destination: Swift.String,
            _ options: Kernel.File.Copy.Options = .init()
        ) -> Kernel.File.Copy.Error? {
            failure {
                try Path.scope(source, destination) { source, destination throws(Kernel.File.Copy.Error) in
                    try Kernel.File.Copy.copy(from: source, to: destination, options: options)
                }
            }
        }
    }

    extension `Kernel.File.Copy Tests`.Test.`Edge Case` {

        @Test(.timeLimit(.minutes(1)))
        func `a source that is a directory, missing or below a file is told apart`() throws {
            let file = try Kernel.File.Test.temporary(content: "copy")
            let destination = Kernel.Temporary.path(prefix: "kernel-copy-refused")
            #expect(`Kernel.File.Copy Tests`.Test.copy("/", destination) == .isDirectory)
            #expect(`Kernel.File.Copy Tests`.Test.copy(destination, destination + "-copy") == .sourceNotFound)
            guard case .operation(let message) = `Kernel.File.Copy Tests`.Test.copy(file.path + "/below", destination) else {
                Issue.record("a path below a file was copied")
                return
            }
            #expect(message.hasPrefix("stat failed"))
            #expect(!Kernel.Temporary.exists(destination))
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a destination that exists is replaced only when that is asked`() throws {
            let source = try Kernel.File.Test.temporary(content: "longer")
            let destination = try Kernel.File.Test.temporary(content: "old")
            typealias Test = `Kernel.File.Copy Tests`.Test
            let size = { try Path.scope(destination.path) { try Kernel.File.Stats.get(path: $0).size } }

            #expect(Test.copy(source.path, destination.path, .init(overwrite: false)) == .destinationExists)
            #expect(try size() == 3)
            #expect(Test.copy(source.path, destination.path, .init(overwrite: true)) == nil)
            #expect(try size() == 6)
            #expect(Test.copy(source.path, "/", .init(overwrite: true)) == .isDirectory)

            let fresh = Kernel.Temporary.path(prefix: "kernel-copy-fresh")
            #expect(Test.copy(source.path, fresh, .init(overwrite: true)) == nil)
            #expect(Kernel.Temporary.exists(fresh))
            Kernel.Temporary.remove(fresh)
            Kernel.File.Test.delete(source)
            Kernel.File.Test.delete(destination)
        }

        #if os(Linux)
            @Test(.timeLimit(.minutes(1)))
            func `a destination that cannot be deleted is reported`() throws {
                let source = try Kernel.File.Test.temporary(content: "copy")
                guard case .unlink = `Kernel.File.Copy Tests`.Test.copy(source.path, "/proc/version", .init(overwrite: true)) else {
                    Issue.record("a file of the kernel was replaced")
                    return
                }
                Kernel.File.Test.delete(source)
            }
        #endif

        @Test(.timeLimit(.minutes(1)))
        func `a link is not made from a file nor over one`() throws {
            let file = try Kernel.File.Test.temporary(content: "copy")
            let link = Kernel.Temporary.path(prefix: "kernel-copy-link")
            defer { Kernel.Temporary.remove(link) }
            try Path.scope(file.path, link) { try Kernel.Link.Symbolic.create(target: $0, at: $1) }
            typealias Test = `Kernel.File.Copy Tests`.Test

            let options = Kernel.File.Copy.Options(overwrite: false, attributes: false, followSymlinks: false)
            #expect(Test.copy(link, file.path, options) == .destinationExists)
            let read = Test.failure {
                try Path.scope(file.path, link) { source, destination throws(Kernel.File.Copy.Error) in
                    try Kernel.File.Copy.copySymlink(from: source, to: destination)
                }
            }
            guard case .operation(let message) = read else {
                Issue.record("a file was read as a link")
                return
            }
            #expect(message.hasPrefix("readlink failed"))
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `permissions and times of a missing file are refused, each by its own name`() throws {
            let missing = Kernel.Temporary.path(prefix: "kernel-copy-gone")
            let permissions = `Kernel.File.Copy Tests`.Test.failure {
                try Path.scope(missing) { path throws(Kernel.File.Copy.Error) in
                    try Kernel.File.Copy.copyPermissions(.standard, to: path)
                }
            }
            let instant = Time.Instant(secondsSinceUnixEpoch: 1)
            let times = `Kernel.File.Copy Tests`.Test.failure {
                try Path.scope(missing) { path throws(Kernel.File.Copy.Error) in
                    try Kernel.File.Copy.copyTimes(access: instant, modification: instant, to: path)
                }
            }
            if case .attributes = permissions {} else { Issue.record("permissions: \(permissions as Any)") }
            if case .times = times {} else { Issue.record("times: \(times as Any)") }
        }

        @Test(.timeLimit(.minutes(1)))
        func `the permissions of the source go to the copy only when attributes are asked`() throws {
            let source = try Kernel.File.Test.temporary(content: "copy")
            let narrow = Kernel.File.Permissions.ownerReadWrite
            try Path.scope(source.path) { try Kernel.File.Attributes.set(narrow, at: $0) }
            for attributes in [true, false] {
                let destination = Kernel.Temporary.path(prefix: "kernel-copy-permissions")
                defer { Kernel.Temporary.remove(destination) }
                #expect(`Kernel.File.Copy Tests`.Test.copy(source.path, destination, .init(attributes: attributes)) == nil)
                let permissions = try Path.scope(destination) { try Kernel.File.Stats.get(path: $0).permissions }
                #expect((permissions == narrow) == attributes)
            }
            Kernel.File.Test.delete(source)
        }

        @Test(.timeLimit(.minutes(1)))
        func `the times of the source go to the copy only when attributes are asked`() throws {
            let source = try Kernel.File.Test.temporary(content: "copy")
            let old = Time.Instant(secondsSinceUnixEpoch: 1_000)
            try Path.scope(source.path) { try Kernel.File.Times.set(access: old, modification: old, at: $0) }
            for attributes in [true, false] {
                let destination = Kernel.Temporary.path(prefix: "kernel-copy-times")
                defer { Kernel.Temporary.remove(destination) }
                #expect(`Kernel.File.Copy Tests`.Test.copy(source.path, destination, .init(attributes: attributes)) == nil)
                let time = try Path.scope(destination) { try Kernel.File.Stats.get(path: $0).modificationTime }
                #expect((time == old) == attributes)
            }
            Kernel.File.Test.delete(source)
        }

        @Test
        func `a failed clone keeps its meaning in the copy`() {
            typealias Failure = Kernel.File.Copy.Error
            #expect(Failure(from: .sourceNotFound) == .sourceNotFound)
            #expect(Failure(from: .destinationExists) == .destinationExists)
            #expect(Failure(from: .permissionDenied) == .permissionDenied)
            #expect(Failure(from: .isDirectory) == .isDirectory)
            for error in [.notSupported, .crossDevice, .platform(code: .EIO, operation: .copy)] as [Kernel.File.Clone.Error] {
                #expect(Failure(from: error) == .operation("clone failed: \(error)"))
            }
        }

        @Test
        func `an error that holds another one names both`() {
            typealias Failure = Kernel.File.Copy.Error
            #expect(Failure.clone(.crossDevice).description == "clone error: \(Kernel.File.Clone.Error.crossDevice)")
            #expect(Failure.unlink(.notFound).description == "unlink error: \(Kernel.File.Delete.Error.notFound)")
            #expect(Failure.attributes(.path(.notFound)).description == "attributes error: \(Kernel.File.Attributes.Error.path(.notFound))")
            #expect(Failure.times(.path(.notFound)).description == "times error: \(Kernel.File.Times.Error.path(.notFound))")
            #expect(Failure.mkdir(.notFound).description == "mkdir error: \(Kernel.Directory.Create.Error.notFound)")
            #expect(Failure.rmdir(.notFound).description == "rmdir error: \(Kernel.Directory.Remove.Error.notFound)")
            #expect(Failure.operation("why").description == "operation failed: why")
        }
    }

#endif
