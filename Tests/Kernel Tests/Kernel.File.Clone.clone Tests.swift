import Kernel
import Kernel_Test_Support
import Testing

@testable import Kernel_File

#if os(Linux)
    import Linux_Kernel
#endif

extension Kernel.File.Clone {
    enum Test {
        @Suite struct Unit {}
    }
}

extension Kernel.File.Clone.Test.Unit {

    @Test(.timeLimit(.minutes(1)))
    func `copyOnly copies an existing file`() throws {
        let source = Kernel.Temporary.path(prefix: "clone-source")
        let destination = Kernel.Temporary.path(prefix: "clone-destination")
        defer {
            Kernel.Temporary.remove(source)
            Kernel.Temporary.remove(destination)
        }

        try Path.scope(source) { path in
            _ = try Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
        }

        let result = try Path.scope(source) { from in
            try Path.scope(destination) { to in
                try Kernel.File.Clone.clone(from: from, to: to, behavior: .copyOnly)
            }
        }
        #expect(result == .copied)

        try Path.scope(destination) { path in
            let fd = try Kernel.File.Open.open(path: path, mode: .read, permissions: 0, options: [])
            let valid = fd.isValid
            #expect(valid)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a missing source is reported`() throws {
        let source = Kernel.Temporary.path(prefix: "clone-missing")
        let destination = Kernel.Temporary.path(prefix: "clone-destination")
        defer { Kernel.Temporary.remove(destination) }

        _ = try Path.scope(source) { from in
            try Path.scope(destination) { to in
                #expect(throws: Kernel.File.Clone.Error.sourceNotFound) {
                    _ = try Kernel.File.Clone.clone(from: from, to: to, behavior: .copyOnly)
                }
            }
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `probe reports no reflink capability`() {
        let capability = Kernel.File.Clone.Capability.probe(at: "clone-probe")
        #expect(capability == .none)
    }

    #if os(Windows)
        @Test
        func `reflinkOrFail is not supported`() throws {
            _ = try Path.scope(Windows.Kernel.Temporary.path(prefix: "clone-a")) { from in
                try Path.scope(Windows.Kernel.Temporary.path(prefix: "clone-b")) { to in
                    #expect(throws: Windows.Kernel.File.Clone.Error.notSupported) {
                        _ = try Windows.Kernel.File.Clone.clone(from: from, to: to, behavior: .reflinkOrFail)
                    }
                }
            }
        }
    #endif
}

#if os(Linux)

    extension Kernel.File.Clone.Test {
        @Suite struct Place {}
    }

    extension Kernel.File.Clone.Test.Place {

        struct Outcome: Equatable {
            var result: Kernel.File.Clone.Result?
            var error: Kernel.File.Clone.Error?
            var left: Bool
        }

        static func place(
            _ source: Swift.String,
            _ behavior: Kernel.File.Clone.Behavior,
            reflink: Result<Bool, Linux.Kernel.File.Clone.Error.Syscall>,
            range: Kernel.File.Clone.Error.Syscall? = nil,
            deleting: Bool = false
        ) throws -> Outcome {
            let destination = Kernel.Temporary.path(prefix: "clone-place")
            defer { Kernel.Temporary.remove(destination) }
            var outcome = Outcome(left: false)
            do throws(Path.String.Error<Kernel.File.Clone.Error>) {
                outcome.result = try Path.scope(source, destination) { from, to throws(Kernel.File.Clone.Error) in
                    try Kernel.File.Clone.place(
                        from: from,
                        to: to,
                        behavior: behavior,
                        reflink: { _, _ throws(Linux.Kernel.File.Clone.Error.Syscall) in try reflink.get() },
                        range: { source, destination, length throws(Kernel.File.Clone.Error.Syscall) in
                            if deleting { Kernel.File.Clone.remove(to) }
                            if let range { throw range }
                            try Kernel.File.Clone.range(source: source, destination: destination, length: length)
                        }
                    )
                }
            } catch {
                outcome.error = error.body
            }
            outcome.left = Kernel.Temporary.exists(destination)
            return outcome
        }

        @Test(.timeLimit(.minutes(1)))
        func `a reflink is asked for by two behaviors and leaves nothing where it alone may do`() throws {
            let file = try Kernel.File.Test.temporary(content: "clone")
            let path = file.path
            let failed = Linux.Kernel.File.Clone.Error.Syscall.platform(code: .EIO, operation: .ficlone)
            #expect(try Self.place(path, .reflinkOrFail, reflink: .success(true)) == Outcome(result: .reflinked, left: true))
            #expect(try Self.place(path, .reflinkOrCopy, reflink: .success(true)) == Outcome(result: .reflinked, left: true))
            #expect(try Self.place(path, .copyOnly, reflink: .success(true)) == Outcome(result: .copied, left: true))
            #expect(try Self.place(path, .reflinkOrCopy, reflink: .success(false)) == Outcome(result: .copied, left: true))
            #expect(try Self.place(path, .reflinkOrCopy, reflink: .failure(failed)) == Outcome(result: .copied, left: true))
            #expect(try Self.place(path, .reflinkOrFail, reflink: .success(false)) == Outcome(error: .notSupported, left: false))
            #expect(
                try Self.place(path, .reflinkOrFail, reflink: .failure(failed))
                    == Outcome(error: .platform(code: .EIO, operation: .ficlone), left: false)
            )
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a copy that fails leaves no destination, also when that is gone already`() throws {
            let file = try Kernel.File.Test.temporary(content: "clone")
            let full = Kernel.File.Clone.Error.Syscall.platform(code: .ENOSPC, operation: .copyFileRange)
            let across = Kernel.File.Clone.Error.Syscall.platform(code: .EXDEV, operation: .copyFileRange)
            let refused = Outcome(error: .platform(code: .ENOSPC, operation: .copyFileRange), left: false)
            #expect(try Self.place(file.path, .copyOnly, reflink: .success(false), range: full) == refused)
            #expect(try Self.place(file.path, .copyOnly, reflink: .success(false), range: full, deleting: true) == refused)
            #expect(
                try Self.place("/tmp", .copyOnly, reflink: .success(false), range: across)
                    == Outcome(error: .isDirectory, left: false)
            )
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a stream into a file that is only read fails`() throws {
            let file = try Kernel.File.Test.temporary(content: "clone")
            try Path.scope(file.path) { path in
                let source = try Kernel.File.Open.open(path: path, mode: .read, permissions: 0, options: [])
                #expect(throws: Kernel.File.Clone.Error.Syscall.platform(code: .EBADF, operation: .copy)) {
                    try Kernel.File.Clone.stream(from: source, to: source)
                }
            }
            Kernel.File.Test.delete(file)
        }

        @Test(.timeLimit(.minutes(1)))
        func `a path below a file is no source, no destination and has no size`() throws {
            let file = try Kernel.File.Test.temporary(content: "clone")
            try Path.scope(file.path + "/below") { path in
                #expect(throws: Kernel.File.Clone.Error.notSupported) { _ = try Kernel.File.Clone.openSource(path) }
                #expect(throws: Kernel.File.Clone.Error.notSupported) { _ = try Kernel.File.Clone.createDestination(path) }
                #expect(throws: Kernel.File.Clone.Error.notSupported) { _ = try Kernel.File.Clone.getSize(path) }
            }
            Kernel.File.Test.delete(file)
        }
    }

#endif
