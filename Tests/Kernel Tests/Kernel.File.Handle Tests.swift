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
#if !os(Windows)

    extension Kernel.File.Handle.Test.Unit {

        @Test(.timeLimit(.minutes(1)))
        func `bytes written through a handle are read back at their offsets`() throws {
            let pathString = Kernel.Temporary.path(prefix: "handle-io")
            defer { Kernel.Temporary.remove(pathString) }

            try Path.scope(pathString) { path in
                let fd = try Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
                let handle = Kernel.File.Handle(
                    descriptor: fd,
                    mode: .buffered,
                    requirements: .unknown(reason: .platformUnsupported)
                )
                let text: [Byte] = [1, 2, 3, 4].map { Byte(UInt8($0)) }
                try handle.write(all: text.span)
                try text.withUnsafeBytes { try unsafe handle.write(all: $0) }
                _ = try handle.write(from: text.span)
                _ = try text.withUnsafeBytes { try unsafe handle.write(from: $0) }
                _ = try handle.pwrite(from: text.span, at: 16)
                _ = try text.withUnsafeBytes { try unsafe handle.pwrite(from: $0, at: 20) }

                var positioned = [Byte](repeating: Byte(UInt8(0)), count: 8)
                var positionedSpan = positioned.mutableSpan
                let count = try handle.pread(into: &positionedSpan, at: 16)
                #expect(count == 8)
                #expect(positioned == text + text)

                var raw = [Byte](repeating: Byte(UInt8(0)), count: 4)
                _ = try raw.withUnsafeMutableBytes { try unsafe handle.pread(into: $0, at: 4) }
                #expect(raw == text)

                var rest = [Byte](repeating: Byte(UInt8(0)), count: 4)
                var restSpan = rest.mutableSpan
                _ = try handle.read(into: &restSpan)
                #expect(rest == text)
                _ = try rest.withUnsafeMutableBytes { try unsafe handle.read(into: $0) }
                #expect(rest == text)

                try handle.close()
            }
        }
    }

#endif
