#if os(Linux) || os(macOS)

    import Kernel
    import Testing

    @Suite
    struct `Kernel.Socket.Send.file Tests` {

        @Test
        func `the bytes of a file from an offset reach the other end of a pair`() throws {
            let file = try Path.scope("/etc/passwd") { path in
                try Kernel.File.Open.open(path: path, mode: .read, permissions: 0, options: [])
            }
            let pair = try Kernel.Socket.Pair.create(kind: .stream)
            var offset = Kernel.File.Offset(Int64(1))
            let sent = try Kernel.Socket.Send.file(
                file,
                offset: &offset,
                count: Kernel.File.Size(Int64(4)),
                to: pair.first
            )
            #expect(sent == Kernel.File.Size(Int64(4)))
            #expect(offset == Kernel.File.Offset(Int64(5)))

            var received = [UInt8](repeating: 0, count: 8)
            let count = try received.withUnsafeMutableBytes { try unsafe Kernel.IO.Read.read(pair.second, into: $0) }
            var expected = [UInt8](repeating: 0, count: 8)
            _ = try expected.withUnsafeMutableBytes {
                try unsafe Kernel.IO.Read.pread(
                    file,
                    into: UnsafeMutableRawBufferPointer(rebasing: $0[..<4]),
                    at: Kernel.File.Offset(Int64(1))
                )
            }
            #expect(count == 4)
            #expect(received == expected)
        }
    }

#endif
