import Kernel
import Kernel_File
import Kernel_Test_Support
import Testing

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
