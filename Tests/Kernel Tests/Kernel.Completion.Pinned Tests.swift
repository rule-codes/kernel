#if os(Linux)

    import Standard_Library_Extensions_Test_Support
    import Testing
    import Kernel_Test_Support
    import Linux_Kernel
    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Completion

    enum `Kernel.Completion.Pinned Tests` {}

    extension `Kernel.Completion.Pinned Tests` {
        @Suite(.serialized, .enabled(if: Linux.Kernel.IO.Uring.isSupported))
        struct `IOUring Pinned Send Tests` {

            private struct Pair: ~Copyable {
                let client: POSIX.Kernel.Descriptor
                let server: POSIX.Kernel.Descriptor
            }

            private static func pair() throws -> Pair {
                let listener = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                try POSIX.Kernel.Socket.Bind.bind(listener, address: POSIX.Kernel.Socket.Address.IPv4.loopback(port: 0))
                try POSIX.Kernel.Socket.Listen.listen(listener)
                let name = try POSIX.Kernel.Socket.Name.local(listener)
                let port = try #require(name.address.ipv4?.port)
                let client = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                try POSIX.Kernel.Socket.Connect.connect(client, address: POSIX.Kernel.Socket.Address.IPv4.loopback(port: port))
                let server = try POSIX.Kernel.Socket.Accept.accept(listener)
                return Pair(client: client, server: server.descriptor)
            }

            @Test(.hang) func `a pinned send ends with a second event, the notice`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let pair = try Self.pair()
                let bytes: [Byte] = (0..<4096).map { Byte(UInt8(truncatingIfNeeded: $0)) }

                var events: [POSIX.Kernel.Completion.Event] = []
                try bytes.withUnsafeBytes { buffer in
                    let address = unsafe try #require(buffer.baseAddress)
                    try completion.submit(
                        .init(
                            opcode: unsafe .send(address: Memory.Address(address), length: 4096),
                            token: .init(9),
                            flags: .pinned
                        ),
                        target: pair.client
                    )
                    while events.isEmpty || events.last?.flags.contains(.more) == true {
                        _ = try completion.wait { event in events.append(event) }
                    }
                }

                #expect(events.count == 2)
                #expect(events.allSatisfy { $0.token == 9 })
                #expect(events.first?.result.value == 4096)
                #expect(events.first?.flags.contains(.more) == true)
                #expect(events.first?.flags.contains(.notice) == false)
                #expect(events.last?.flags.contains(.notice) == true)
                #expect(events.last?.flags.contains(.more) == false)

                var received: [Byte] = Array(repeating: Byte(0), count: 4096)
                var count = 0
                while count < 4096 {
                    let start = count
                    let read = try received.withUnsafeMutableBytes { buffer in
                        try unsafe POSIX.Kernel.IO.Read.read(
                            pair.server,
                            into: UnsafeMutableRawBufferPointer(rebasing: buffer[start...])
                        )
                    }
                    count += Int(bitPattern: read)
                }
                #expect(received == bytes)
                completion.close()
            }
        }
    }

#endif
