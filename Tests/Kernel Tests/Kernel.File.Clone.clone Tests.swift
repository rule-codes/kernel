import Kernel
import Kernel_Test_Support
import Testing

extension POSIX.Kernel.File.Clone {
    enum Test {
        @Suite struct Unit {}
    }
}

extension POSIX.Kernel.File.Clone.Test.Unit {

    @Test
    func `copyOnly copies an existing file`() throws {
        let source = POSIX.Kernel.Temporary.path(prefix: "clone-source")
        let destination = POSIX.Kernel.Temporary.path(prefix: "clone-destination")
        defer {
            POSIX.Kernel.Temporary.remove(source)
            POSIX.Kernel.Temporary.remove(destination)
        }

        try Path.scope(source) { path in
            _ = try POSIX.Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
        }

        let result = try Path.scope(source) { from in
            try Path.scope(destination) { to in
                try POSIX.Kernel.File.Clone.clone(from: from, to: to, behavior: .copyOnly)
            }
        }
        #expect(result == .copied)

        try Path.scope(destination) { path in
            let fd = try POSIX.Kernel.File.Open.open(path: path, mode: .read, permissions: 0, options: [])
            let valid = fd.isValid
            #expect(valid)
        }
    }

    @Test
    func `a missing source is reported`() throws {
        let source = POSIX.Kernel.Temporary.path(prefix: "clone-missing")
        let destination = POSIX.Kernel.Temporary.path(prefix: "clone-destination")
        defer { POSIX.Kernel.Temporary.remove(destination) }

        _ = try Path.scope(source) { from in
            try Path.scope(destination) { to in
                #expect(throws: POSIX.Kernel.File.Clone.Error.sourceNotFound) {
                    _ = try POSIX.Kernel.File.Clone.clone(from: from, to: to, behavior: .copyOnly)
                }
            }
        }
    }

    @Test
    func `probe reports no reflink capability`() {
        let capability = POSIX.Kernel.File.Clone.Capability.probe(at: "clone-probe")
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
