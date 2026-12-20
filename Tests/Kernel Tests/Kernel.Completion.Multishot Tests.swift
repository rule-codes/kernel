#if os(Linux)

    import Testing
    import Kernel_Test_Support
    import Linux_Kernel
    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Completion

    enum `Kernel.Completion.Multishot Tests` {}

    extension `Kernel.Completion.Multishot Tests` {
        @Suite(.serialized, .enabled(if: Linux.Kernel.IO.Uring.isSupported))
        struct `IOUring Multishot Tests` {

            private struct Listener: ~Copyable {
                let descriptor: POSIX.Kernel.Descriptor
                let port: IETF.RFC.`768`.Port

                init() throws {
                    let descriptor = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                    let any = POSIX.Kernel.Socket.Address.IPv4.loopback(port: 0)
                    try POSIX.Kernel.Socket.Bind.bind(descriptor, address: any)
                    try POSIX.Kernel.Socket.Listen.listen(descriptor)
                    let name = try POSIX.Kernel.Socket.Name.local(descriptor)
                    self.port = try #require(name.address.ipv4?.port)
                    self.descriptor = descriptor
                }
            }

            private static let cancelled: Int32 = -125

            private static let noBuffers: Int32 = -105

            private static func connect(to port: IETF.RFC.`768`.Port) throws -> POSIX.Kernel.Descriptor {
                let descriptor = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                let address = POSIX.Kernel.Socket.Address.IPv4.loopback(port: port)
                try POSIX.Kernel.Socket.Connect.connect(descriptor, address: address)
                return descriptor
            }

            @Test(.timeLimit(.minutes(1))) func `one accept submission gives several connections`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let listener = try Listener()

                try completion.submit(
                    .init(opcode: .accept, token: .init(7), flags: .multishot),
                    target: listener.descriptor
                )
                try completion.flush()

                let first = try Self.connect(to: listener.port)
                let second = try Self.connect(to: listener.port)
                let third = try Self.connect(to: listener.port)

                var events: [POSIX.Kernel.Completion.Event] = []
                while events.count < 3 {
                    _ = try completion.wait { event in events.append(event) }
                }

                #expect(events.count == 3)
                #expect(events.allSatisfy { $0.token == 7 })
                #expect(events.allSatisfy { $0.result.isSuccess })
                #expect(events.allSatisfy { $0.flags.contains(.more) })

                let accepted = events.compactMap(\.result.value)
                #expect(Set(accepted).count == 3)
                for raw in accepted {
                    _ = POSIX.Kernel.Descriptor(_rawValue: raw)
                }

                _ = consume first
                _ = consume second
                _ = consume third
                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a cancelled series ends with one last completion`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let listener = try Listener()

                try completion.submit(
                    .init(opcode: .accept, token: .init(7), flags: .multishot),
                    target: listener.descriptor
                )
                try completion.flush()

                let first = try Self.connect(to: listener.port)
                var events: [POSIX.Kernel.Completion.Event] = []
                while events.isEmpty {
                    _ = try completion.wait { event in events.append(event) }
                }
                #expect(events.count == 1)
                #expect(events.first?.flags.contains(.more) == true)
                if let raw = events.first?.result.value {
                    _ = POSIX.Kernel.Descriptor(_rawValue: raw)
                }

                try completion.submit(.init(opcode: .cancel(target: .init(7)), token: .init(8)))

                var series: [POSIX.Kernel.Completion.Event] = []
                var cancels: [POSIX.Kernel.Completion.Event] = []
                while series.isEmpty || cancels.isEmpty {
                    _ = try completion.wait { event in
                        if event.token == 7 { series.append(event) } else { cancels.append(event) }
                    }
                }

                #expect(series.count == 1)
                #expect(series.first?.flags.contains(.more) == false)
                #expect(series.first?.result.rawValue == Self.cancelled)
                #expect(cancels.count == 1)
                #expect(cancels.first?.token == 8)
                #expect(cancels.first?.result.isSuccess == true)

                let second = try Self.connect(to: listener.port)
                var late = 0
                let deadline = Clock.Continuous.Deadline.after(.milliseconds(50), from: Clock.Continuous.now)
                let end = try completion.wait(until: deadline) { _ in late += 1 }
                #expect(end == .deadline)
                #expect(late == 0)

                _ = consume first
                _ = consume second
                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a receive series ends with an error when its group has no buffer`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let listener = try Listener()
                let client = try Self.connect(to: listener.port)

                try completion.submit(.init(opcode: .accept, token: .init(1)), target: listener.descriptor)
                var raw: Int32?
                while raw == nil {
                    _ = try completion.wait { event in raw = event.result.value }
                }
                let server = POSIX.Kernel.Descriptor(_rawValue: try #require(raw))

                try completion.submit(
                    .init(
                        opcode: .receive(address: 0, length: 0),
                        token: .init(2),
                        bufferGroup: .init(3),
                        flags: .multishot
                    ),
                    target: server
                )
                try completion.flush()

                let byte: [Byte] = [Byte(0x2A)]
                _ = try POSIX.Kernel.Socket.Send.send(client, from: byte.span)

                var events: [POSIX.Kernel.Completion.Event] = []
                while events.isEmpty {
                    _ = try completion.wait { event in events.append(event) }
                }

                #expect(events.count == 1)
                #expect(events.first?.token == 2)
                #expect(events.first?.flags.contains(.more) == false)
                #expect(events.first?.result.rawValue == Self.noBuffers)

                _ = consume client
                completion.close()
            }

            @Test func `multishot on an operation without a series is refused`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                #expect(throws: POSIX.Kernel.Completion.Error.platform(.EINVAL)) {
                    try completion.submit(.init(opcode: .noOperation, token: .init(1), flags: .multishot))
                }

                completion.close()
            }
        }
    }

#endif
