import Kernel
import Kernel_File
import Kernel_Test_Support
import Testing

extension Kernel.File.Handle {
    enum Test {
        @Suite struct Unit {}
    }
}

extension Kernel.File.Handle.Test.Unit {

    @Test(.timeLimit(.minutes(1)))
    func `the mode initializer keeps the descriptor, mode and requirements`() throws {
        let pathString = Kernel.Temporary.path(prefix: "handle")
        defer { Kernel.Temporary.remove(pathString) }

        try Path.scope(pathString) { path in
            let fd = try Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
            let handle = Kernel.File.Handle(
                descriptor: fd,
                mode: .buffered,
                requirements: .unknown(reason: .platformUnsupported)
            )
            let valid = handle.descriptor.isValid
            #expect(valid)
            #expect(handle.direct == .buffered)
            #expect(handle.requirements == .unknown(reason: .platformUnsupported))
        }
    }
}
