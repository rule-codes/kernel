import Kernel_Test_Support
import Testing

@testable import Kernel
@testable import Kernel_File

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
                try Kernel.File.Open.open(path: path, mode: .write, permissions: .ownerReadWrite, options: [.create, .exclusive])
            }
            try Kernel.Close.close(descriptor)
        }

        static func inode(_ path: Swift.String) throws -> Kernel.Inode {
            try Path.scope(path) { try Kernel.File.Stats.lget(path: $0).inode }
        }

        static func exclusive(
            from source: Swift.String,
            to destination: Swift.String
        ) throws -> Kernel.File.Move.Error? {
            try Path.scope(source, destination) { source, destination in
                do throws(Kernel.File.Move.Error) {
                    try Kernel.File.Move.exclusive(from: source, to: destination)
                    return nil
                } catch {
                    return error
                }
            }
        }

        static func delete(_ path: Swift.String) {
            Kernel.Temporary.remove(path)
        }
    }

    extension `Kernel.File.Move Tests`.Test.Unit {

        @Test
        func `exclusive renames onto a free destination`() throws {
            let source = Kernel.Temporary.path(prefix: "kernel-move-exclusive-src")
            let destination = Kernel.Temporary.path(prefix: "kernel-move-exclusive-dst")
            try `Kernel.File.Move Tests`.Test.create(source)
            defer {
                `Kernel.File.Move Tests`.Test.delete(source)
                `Kernel.File.Move Tests`.Test.delete(destination)
            }
            let sourceInode = try `Kernel.File.Move Tests`.Test.inode(source)

            let error = try `Kernel.File.Move Tests`.Test.exclusive(from: source, to: destination)

            #expect(error == nil)
            #expect(try `Kernel.File.Move Tests`.Test.inode(destination) == sourceInode)
            #expect(!Kernel.Temporary.exists(source))
        }

        @Test
        func `exclusive refuses an existing destination and leaves both files in place`() throws {
            let source = Kernel.Temporary.path(prefix: "kernel-move-exclusive-src")
            let destination = Kernel.Temporary.path(prefix: "kernel-move-exclusive-dst")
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
            let source = Kernel.Temporary.path(prefix: "kernel-move-exclusive-src")
            let destination = Kernel.Temporary.path(prefix: "kernel-move-exclusive-dst")
            let missing = Kernel.Temporary.path(prefix: "kernel-move-exclusive-missing")
            try `Kernel.File.Move Tests`.Test.create(source)
            try Path.scope(missing, destination) { missing, destination in
                try Kernel.Link.Symbolic.create(target: missing, at: destination)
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
#if !os(Windows)

    extension `Kernel.File.Move Tests`.Test.`Edge Case` {

        static func moved(_ outcomes: [ISO.`9945`.Kernel.File.Rename.Error?]) -> (error: Kernel.File.Move.Error?, calls: Int) {
            var calls = 0
            do throws(Kernel.File.Move.Error) {
                try Kernel.File.Move.exclusive { () throws(ISO.`9945`.Kernel.File.Rename.Error) in
                    calls += 1
                    if let error = outcomes[calls - 1] { throw error }
                }
                return (nil, calls)
            } catch {
                return (error, calls)
            }
        }

        @Test
        func `a refused rename keeps its meaning and an interrupted one is tried again`() {
            #expect(Self.moved([.exists]) == (.exists, 1))
            #expect(Self.moved([.notSupported(.ENOTSUP)]) == (.notSupported, 1))
            #expect(Self.moved([.permission(.EPERM)]) == (.permission, 1))
            #expect(Self.moved([.platform(.EXDEV)]) == (Kernel.File.Move.Error(code: .EXDEV), 1))
            #expect(Self.moved([.platform(.EINTR), .platform(.EINTR), nil]) == (nil, 3))
        }
    }

#endif
