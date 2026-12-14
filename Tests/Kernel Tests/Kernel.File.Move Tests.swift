import Kernel_Test_Support
import Testing

@testable import Kernel

enum `Kernel.File.Move Tests` {}

extension `Kernel.File.Move Tests` {
    @Suite struct Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
    }
}

#if !os(Windows)

    extension `Kernel.File.Move Tests`.Test {

        static func create(_ path: Swift.String) throws {
            let descriptor = try Path.scope(path) { path in
                try POSIX.Kernel.File.Open.open(path: path, mode: .write, permissions: .ownerReadWrite, options: [.create, .exclusive])
            }
            try POSIX.Kernel.Close.close(descriptor)
        }

        static func inode(_ path: Swift.String) throws -> POSIX.Kernel.Inode {
            try Path.scope(path) { try POSIX.Kernel.File.Stats.lget(path: $0).inode }
        }

        static func exclusive(
            from source: Swift.String,
            to destination: Swift.String
        ) throws -> POSIX.Kernel.File.Move.Error? {
            try Path.scope(source, destination) { source, destination in
                do throws(POSIX.Kernel.File.Move.Error) {
                    try POSIX.Kernel.File.Move.exclusive(from: source, to: destination)
                    return nil
                } catch {
                    return error
                }
            }
        }

        static func delete(_ path: Swift.String) {
            POSIX.Kernel.Temporary.remove(path)
        }
    }

    extension `Kernel.File.Move Tests`.Test.Unit {

        @Test
        func `exclusive renames onto a free destination`() throws {
            let source = POSIX.Kernel.Temporary.path(prefix: "kernel-move-exclusive-src")
            let destination = POSIX.Kernel.Temporary.path(prefix: "kernel-move-exclusive-dst")
            try `Kernel.File.Move Tests`.Test.create(source)
            defer {
                `Kernel.File.Move Tests`.Test.delete(source)
                `Kernel.File.Move Tests`.Test.delete(destination)
            }
            let sourceInode = try `Kernel.File.Move Tests`.Test.inode(source)

            let error = try `Kernel.File.Move Tests`.Test.exclusive(from: source, to: destination)

            #expect(error == nil)
            #expect(try `Kernel.File.Move Tests`.Test.inode(destination) == sourceInode)
            #expect(!POSIX.Kernel.Temporary.exists(source))
        }

        @Test
        func `exclusive refuses an existing destination and leaves both files in place`() throws {
            let source = POSIX.Kernel.Temporary.path(prefix: "kernel-move-exclusive-src")
            let destination = POSIX.Kernel.Temporary.path(prefix: "kernel-move-exclusive-dst")
            try `Kernel.File.Move Tests`.Test.create(source)
            try `Kernel.File.Move Tests`.Test.create(destination)
            defer {
                `Kernel.File.Move Tests`.Test.delete(source)
                `Kernel.File.Move Tests`.Test.delete(destination)
            }
            let sourceInode = try `Kernel.File.Move Tests`.Test.inode(source)
            let destinationInode = try `Kernel.File.Move Tests`.Test.inode(destination)

            let error = try `Kernel.File.Move Tests`.Test.exclusive(from: source, to: destination)

            #expect(error == .exists)
            #expect(try `Kernel.File.Move Tests`.Test.inode(source) == sourceInode)
            #expect(try `Kernel.File.Move Tests`.Test.inode(destination) == destinationInode)
        }
    }

    extension `Kernel.File.Move Tests`.Test.`Edge Case` {

        @Test
        func `exclusive refuses a dangling symlink at the destination`() throws {
            let source = POSIX.Kernel.Temporary.path(prefix: "kernel-move-exclusive-src")
            let destination = POSIX.Kernel.Temporary.path(prefix: "kernel-move-exclusive-dst")
            let missing = POSIX.Kernel.Temporary.path(prefix: "kernel-move-exclusive-missing")
            try `Kernel.File.Move Tests`.Test.create(source)
            try Path.scope(missing, destination) { missing, destination in
                try POSIX.Kernel.Link.Symbolic.create(target: missing, at: destination)
            }
            defer {
                `Kernel.File.Move Tests`.Test.delete(source)
                `Kernel.File.Move Tests`.Test.delete(destination)
            }
            let sourceInode = try `Kernel.File.Move Tests`.Test.inode(source)
            let linkInode = try `Kernel.File.Move Tests`.Test.inode(destination)

            let error = try `Kernel.File.Move Tests`.Test.exclusive(from: source, to: destination)

            #expect(error == .exists)
            #expect(try `Kernel.File.Move Tests`.Test.inode(source) == sourceInode)
            #expect(try `Kernel.File.Move Tests`.Test.inode(destination) == linkInode)
        }
    }

#endif
