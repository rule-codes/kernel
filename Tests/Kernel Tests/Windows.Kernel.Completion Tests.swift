#if os(Windows)

    import Kernel_Completion
    import Kernel_Test_Support
    import Microsoft_Windows_32_Kernel_Socket
    import Testing

    enum `Windows.Kernel.Completion Tests` {}

    extension `Windows.Kernel.Completion Tests` {
        @Suite(.serialized)
        struct `Port Tests` {
            typealias Socket = Microsoft.Windows32.Kernel.Socket
            typealias Token = Windows.Kernel.Completion.Token
            typealias Result = Windows.Kernel.Completion.Event.Result

            static func collect(
                _ completion: borrowing Windows.Kernel.Completion,
                count: Int
            ) throws -> [Token: Result] {
                var results: [Token: Result] = [:]
                let deadline = Clock.Continuous.Deadline.after(.seconds(5), from: Clock.Continuous.now)
                while results.count < count {
                    let end = try completion.wait(until: deadline) { results[$0.token] = $0.result }
                    if end.contains(.deadline) { break }
                }
                return results
            }

            @Test func `a no operation completes with zero`() throws {
                let completion = try Windows.Kernel.Completion.port()
                try completion.submit(.init(opcode: .noOperation, token: Token(42)))
                #expect(try completion.flush() > .zero)

                let results = try Self.collect(completion, count: 1)
                #expect(results[Token(42)] == Result(rawValue: 0))

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a wait ends at its deadline`() throws {
                let completion = try Windows.Kernel.Completion.port()

                let start = Clock.Continuous.now
                let deadline = Clock.Continuous.Deadline.after(.milliseconds(50), from: start)
                var events = 0
                let end = try completion.wait(until: deadline) { _ in events += 1 }

                #expect(end == .deadline)
                #expect(events == 0)
                #expect(Clock.Continuous.now.offset - start.offset >= .milliseconds(50))

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a wakeup from another thread ends a wait`() throws {
                let completion = try Windows.Kernel.Completion.port()
                let wakeup = completion.wakeup

                let handle = try Windows.Kernel.Thread.spawn {
                    wakeup.wake()
                }
                var events = 0
                let end = try completion.wait { _ in events += 1 }
                try handle.join()

                #expect(end == .wakeup)
                #expect(events == 0)

                completion.close()
            }

            @Test func `a write, a read and a read at the end of a file complete through the port`() throws {
                let pathString = Windows.Kernel.Temporary.path(prefix: "kernel-completion")
                try Path.scope(pathString) { path in
                    let file = try Windows.Kernel.File.Open.open(
                        path: path,
                        mode: .readWrite,
                        permissions: .standard,
                        options: [.create, .truncate, .overlapped]
                    )
                    defer {
                        do throws(Windows.Kernel.File.Delete.Error) {
                            try Windows.Kernel.File.Delete.delete(path)
                        } catch {
                        }
                    }

                    let completion = try Windows.Kernel.Completion.port()
                    try completion.attach(file)

                    var message: [UInt8] = [0x70, 0x6F, 0x72, 0x74]
                    try message.withUnsafeMutableBytes { from in
                        try completion.submit(
                            .init(
                                opcode: .write(
                                    address: unsafe Memory.Address(from.baseAddress!),
                                    length: 4,
                                    offset: 0
                                ),
                                token: Token(1)
                            ),
                            target: file
                        )
                        let written = try Self.collect(completion, count: 1)
                        #expect(written[Token(1)]?.value == 4)
                    }

                    var read = [UInt8](repeating: 0, count: 8)
                    try read.withUnsafeMutableBytes { into in
                        try completion.submit(
                            .init(
                                opcode: .read(
                                    address: unsafe Memory.Address(into.baseAddress!),
                                    length: 8,
                                    offset: 0
                                ),
                                token: Token(2)
                            ),
                            target: file
                        )
                        let done = try Self.collect(completion, count: 1)
                        #expect(done[Token(2)]?.value == 4)
                    }
                    #expect(Array(read.prefix(4)) == message)

                    try read.withUnsafeMutableBytes { into in
                        try completion.submit(
                            .init(
                                opcode: .read(
                                    address: unsafe Memory.Address(into.baseAddress!),
                                    length: 8,
                                    offset: 4
                                ),
                                token: Token(3)
                            ),
                            target: file
                        )
                        let done = try Self.collect(completion, count: 1)
                        #expect(done[Token(3)] == Result(rawValue: 0))
                    }

                    completion.close()
                }
            }

            @Test(.timeLimit(.minutes(1))) func `accept, connect, send and receive complete through the port`() throws {
                try Socket.startup()
                defer { Socket.cleanup() }

                let completion = try Windows.Kernel.Completion.port()

                let listener = try Socket.Overlapped.create(family: .inet, type: .stream, protocol: .tcp)
                try Socket.bind(listener, address: .loopback())
                try Socket.listen(listener, backlog: .small)
                let bound = try Socket.localAddress(listener)
                try completion.attach(listener)

                let client = try Socket.Overlapped.create(family: .inet, type: .stream, protocol: .tcp)
                try Socket.bind(client, address: .loopback())
                try completion.attach(client)

                try completion.submit(.init(opcode: .accept(family: .inet), token: Token(1)), target: listener)
                try completion.submit(.init(opcode: .connect(address: bound), token: Token(2)), target: client)

                let connected = try Self.collect(completion, count: 2)
                #expect(connected[Token(1)] == Result(rawValue: 0))
                #expect(connected[Token(2)] == Result(rawValue: 0))

                guard let server = completion.accepted(Token(1)) else {
                    Issue.record("the accept gave no socket")
                    return
                }
                let again = completion.accepted(Token(1))
                let none =
                    switch consume again {
                    case .none: true
                    case .some: false
                    }
                #expect(none)

                var message: [UInt8] = [0x70, 0x69, 0x6E, 0x67]
                var received = [UInt8](repeating: 0, count: 16)
                try received.withUnsafeMutableBytes { into in
                    try completion.submit(
                        .init(
                            opcode: .receive(address: unsafe Memory.Address(into.baseAddress!), length: 16),
                            token: Token(3)
                        ),
                        target: server
                    )
                    try message.withUnsafeMutableBytes { from in
                        try completion.submit(
                            .init(
                                opcode: .send(address: unsafe Memory.Address(from.baseAddress!), length: 4),
                                token: Token(4)
                            ),
                            target: client
                        )
                        let moved = try Self.collect(completion, count: 2)
                        #expect(moved[Token(3)]?.value == 4)
                        #expect(moved[Token(4)]?.value == 4)
                    }
                }
                #expect(Array(received.prefix(4)) == message)

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a cancel ends a pending receive with operation aborted`() throws {
                try Socket.startup()
                defer { Socket.cleanup() }

                let completion = try Windows.Kernel.Completion.port()
                let socket = try Socket.Overlapped.create(family: .inet, type: .datagram, protocol: .udp)
                try Socket.bind(socket, address: .loopback())
                try completion.attach(socket)

                var received = [UInt8](repeating: 0, count: 8)
                try received.withUnsafeMutableBytes { into in
                    try completion.submit(
                        .init(
                            opcode: .receive(address: unsafe Memory.Address(into.baseAddress!), length: 8),
                            token: Token(1)
                        ),
                        target: socket
                    )
                    try completion.submit(.init(opcode: .cancel(target: Token(1)), token: Token(2)))

                    let results = try Self.collect(completion, count: 2)
                    #expect(results[Token(2)] == Result(rawValue: 0))
                    #expect(results[Token(1)]?.failure == Error::Error(code: .win32(995)))
                }

                completion.close()
            }

            @Test func `a cancel of a token not in flight ends with not found`() throws {
                let completion = try Windows.Kernel.Completion.port()
                try completion.submit(.init(opcode: .cancel(target: Token(9)), token: Token(1)))

                let results = try Self.collect(completion, count: 1)
                #expect(results[Token(1)]?.failure == Error::Error(code: .win32(1168)))

                completion.close()
            }
        }
    }
#endif
