#if os(Linux)

    import Testing
    import Synchronization
    import Kernel_Test_Support
    import Linux_Kernel
    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Completion

    enum `Kernel.Completion.Buffer.Supply Tests` {}

    extension `Kernel.Completion.Buffer.Supply Tests` {
        @Suite(.serialized, .enabled(if: Linux.Kernel.IO.Uring.isSupported))
        struct `IOUring Supply Tests` {

            private struct Pair: ~Copyable {
                let client: POSIX.Kernel.Descriptor
                let server: POSIX.Kernel.Descriptor
            }

            private static func pair(on completion: borrowing POSIX.Kernel.Completion) throws -> Pair {
                let listener = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                try POSIX.Kernel.Socket.Bind.bind(listener, address: POSIX.Kernel.Socket.Address.IPv4.loopback(port: 0))
                try POSIX.Kernel.Socket.Listen.listen(listener)
                let name = try POSIX.Kernel.Socket.Name.local(listener)
                let port = try #require(name.address.ipv4?.port)

                let client = try POSIX.Kernel.Socket.Create.create(domain: .inet, kind: .stream)
                try POSIX.Kernel.Socket.Connect.connect(client, address: POSIX.Kernel.Socket.Address.IPv4.loopback(port: port))

                try completion.submit(.init(opcode: .accept, token: .init(1)), target: listener)
                var raw: Int32?
                while raw == nil {
                    _ = try completion.wait { event in raw = event.result.value }
                }
                return Pair(client: client, server: POSIX.Kernel.Descriptor(_rawValue: try #require(raw)))
            }

            private static func receive(
                on completion: borrowing POSIX.Kernel.Completion,
                from server: borrowing POSIX.Kernel.Descriptor,
                group: POSIX.Kernel.Completion.Buffer.Group,
                token: POSIX.Kernel.Completion.Token
            ) throws -> POSIX.Kernel.Completion.Event {
                try completion.submit(
                    .init(
                        opcode: .receive(address: 0, length: 0),
                        token: token,
                        bufferGroup: group,
                        flags: .bufferSelect
                    ),
                    target: server
                )
                var received: POSIX.Kernel.Completion.Event?
                while received == nil {
                    _ = try completion.wait { event in
                        if event.token == token { received = event }
                    }
                }
                return try #require(received)
            }

            private struct Missing: Swift.Error {}

            private final class Held: Sendable {
                // SAFETY: a Mutex: the holder is shared and drops a noncopyable buffer once; neither an atomic nor single ownership can express that.
                private let buffer: Mutex<POSIX.Kernel.Completion.Buffer.Provided?>

                init(_ buffer: consuming POSIX.Kernel.Completion.Buffer.Provided) {
                    self.buffer = Mutex(buffer)
                }

                func release() {
                    buffer.withLock { $0 = nil }
                }
            }

            private static func bytes(of buffer: borrowing POSIX.Kernel.Completion.Buffer.Provided) -> [Byte] {
                let span = buffer.span
                var bytes: [Byte] = []
                for index in span.indices {
                    bytes.append(span[index])
                }
                return bytes
            }

            private static func taken(
                from supply: borrowing POSIX.Kernel.Completion.Buffer.Supply,
                _ event: POSIX.Kernel.Completion.Event
            ) throws -> POSIX.Kernel.Completion.Buffer.Provided {
                switch try supply.take(event) {
                case .some(let buffer): return buffer
                case .none: throw Missing()
                }
            }

            private static func send(_ text: Swift.String, to client: borrowing POSIX.Kernel.Descriptor) throws {
                let bytes: [Byte] = text.utf8.map { Byte($0) }
                _ = try POSIX.Kernel.Socket.Send.send(client, from: bytes.span)
            }

            @Test func `receives fill the kernel's buffers`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let supply = try completion.provide(group: .init(5), count: 4, size: 64)
                let pair = try Self.pair(on: completion)

                try Self.send("hello", to: pair.client)
                let first = try Self.taken(from: supply, Self.receive(on: completion, from: pair.server, group: .init(5), token: .init(2)))
                try Self.send("world!", to: pair.client)
                let second = try Self.taken(from: supply, Self.receive(on: completion, from: pair.server, group: .init(5), token: .init(3)))

                let counts = (first.count, second.count)
                #expect(counts == (5, 6))
                let indices = (first.index, second.index)
                let received = (Self.bytes(of: first), Self.bytes(of: second))
                #expect(indices.0 != indices.1)
                #expect(received.0 == "hello".utf8.map { Byte($0) })
                #expect(received.1 == "world!".utf8.map { Byte($0) })

                _ = consume first
                _ = consume second
                _ = consume pair
                _ = consume supply
                completion.close()
            }

            @Test func `a dropped buffer is used again`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let supply = try completion.provide(group: .init(6), count: 1, size: 64)
                let pair = try Self.pair(on: completion)

                for round in 0..<3 {
                    let text = "round \(round)"
                    try Self.send(text, to: pair.client)
                    let event = try Self.receive(on: completion, from: pair.server, group: .init(6), token: .init(10))
                    let buffer = try Self.taken(from: supply, event)
                    let index = buffer.index
                    let received = Self.bytes(of: buffer)
                    #expect(index == .init(0))
                    #expect(received == text.utf8.map { Byte($0) })
                    _ = consume buffer
                }

                _ = consume pair
                _ = consume supply
                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `buffers given back from two tasks at once are all used again`() async throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let supply = try completion.provide(group: .init(9), count: 2, size: 64)
                let pair = try Self.pair(on: completion)

                for round in 0..<200 {
                    try Self.send("a", to: pair.client)
                    let first = try Self.taken(
                        from: supply,
                        Self.receive(on: completion, from: pair.server, group: .init(9), token: .init(30))
                    )
                    try Self.send("b", to: pair.client)
                    let second = try Self.taken(
                        from: supply,
                        Self.receive(on: completion, from: pair.server, group: .init(9), token: .init(31))
                    )
                    #expect(first.index != second.index, "round \(round)")
                    let held = [Held(first), Held(second)]
                    await withTaskGroup(of: Void.self) { group in
                        for slot in held {
                            group.addTask { slot.release() }
                        }
                    }
                }

                _ = consume pair
                _ = consume supply
                completion.close()
            }

            @Test func `an empty supply gives the typed error`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let supply = try completion.provide(group: .init(7), count: 1, size: 64)
                let pair = try Self.pair(on: completion)

                try Self.send("held", to: pair.client)
                let held = try Self.taken(
                    from: supply,
                    Self.receive(on: completion, from: pair.server, group: .init(7), token: .init(20))
                )

                try Self.send("more", to: pair.client)
                let event = try Self.receive(on: completion, from: pair.server, group: .init(7), token: .init(21))
                #expect(throws: POSIX.Kernel.Completion.Error.exhausted) {
                    _ = try supply.take(event)
                }

                _ = consume held
                _ = consume pair
                _ = consume supply
                completion.close()
            }

            private final class Ending: Sendable {
                // SAFETY: a Mutex: the holder is shared and drops a noncopyable supply once; neither an atomic nor single ownership can express that.
                private let supply: Mutex<POSIX.Kernel.Completion.Buffer.Supply?>

                init(_ supply: consuming POSIX.Kernel.Completion.Buffer.Supply) {
                    self.supply = Mutex(supply)
                }

                func release() {
                    supply.withLock { $0 = nil }
                }
            }

            @Test func `a group is provided again after its supply ended`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let first = try completion.provide(group: .init(11), count: 2, size: 64)
                #expect(throws: POSIX.Kernel.Completion.Error.platform(.EEXIST)) {
                    _ = try completion.provide(group: .init(11), count: 2, size: 64)
                }
                _ = consume first

                let second = try completion.provide(group: .init(11), count: 4, size: 64)
                let count = second.count
                #expect(count == 4)
                _ = consume second
                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a supply ended from another task leaves the ring usable`() async throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                for round in 0..<200 {
                    let ending = Ending(try completion.provide(group: .init(12), count: 2, size: 64))
                    let token = POSIX.Kernel.Completion.Token(UInt64(round) + 1)
                    try await withThrowingTaskGroup(of: Void.self) { group in
                        group.addTask { ending.release() }
                        try completion.submit(.init(opcode: .noOperation, token: token))
                        var result: Int32?
                        while result == nil {
                            _ = try completion.wait { event in
                                if event.token == token { result = event.result.value }
                            }
                        }
                        #expect(result == 0, "round \(round)")
                        try await group.waitForAll()
                    }
                }
                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a supply may end after its completion`() async throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let ending = Ending(try completion.provide(group: .init(13), count: 2, size: 64))
                completion.close()
                await Task { ending.release() }.value
            }

            @Test func `an event that reaches past its buffer is refused`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let supply = try completion.provide(group: .init(14), count: 2, size: 64)
                let past: [(result: Int32, index: UInt16)] = [(65, 0), (1, 2)]
                for event in past {
                    #expect(throws: POSIX.Kernel.Completion.Error.invalidSlot) {
                        _ = try supply.take(
                            .init(token: .init(1), result: .init(rawValue: event.result), buffer: .init(event.index))
                        )
                    }
                }
                let whole = try Self.taken(from: supply, .init(token: .init(1), result: .init(rawValue: 64), buffer: .init(1)))
                let count = whole.count
                #expect(count == 64)
                _ = consume whole
                _ = consume supply
                completion.close()
            }

            @Test func `a count that is not a power of two is refused`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                #expect(throws: POSIX.Kernel.Completion.Error.platform(.EINVAL)) {
                    _ = try completion.provide(group: .init(8), count: 3, size: 64)
                }
                completion.close()
            }
        }
    }

#endif
