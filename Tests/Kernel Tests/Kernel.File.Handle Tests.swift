import Kernel
import Kernel_Test_Support
import Testing

extension POSIX.Kernel.File.Handle {
    enum Test {
        @Suite struct Unit {}
    }
}

extension POSIX.Kernel.File.Handle.Test.Unit {

    @Test
    func `the mode initializer keeps the descriptor, mode and requirements`() throws {
        let pathString = POSIX.Kernel.Temporary.path(prefix: "handle")
        defer { POSIX.Kernel.Temporary.remove(pathString) }

        try Path.scope(pathString) { path in
            let fd = try POSIX.Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
            let handle = POSIX.Kernel.File.Handle(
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
