#if os(Linux)

    import Testing
    import Kernel_Test_Support
    import Linux_Kernel
    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Completion

    enum `Kernel.Completion.IO.Uring.Integration Tests` {}

    extension `Kernel.Completion.IO.Uring.Integration Tests` {
        @Suite(.serialized, .enabled(if: Linux.Kernel.IO.Uring.isSupported))
        struct `IOUring Integration Tests` {

            @Test func `factory creates valid completion resource`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                let hasNotification = completion.notification != nil
                #expect(hasNotification)

                let multishot = completion.capabilities.multishot
                #expect(multishot)

                let provided = completion.capabilities.buffers.provided
                #expect(provided)

                completion.close()
            }

            @Test func `nop submit flush drain round-trip`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                let token = POSIX.Kernel.Completion.Token(42)
                let submission = POSIX.Kernel.Completion.Submission(opcode: .noOperation, token: token)
                try completion.submit(submission)

                let flushed = try completion.flush()
                #expect(flushed > .zero)

                var receivedTokens: [POSIX.Kernel.Completion.Token] = []
                var receivedResults: [POSIX.Kernel.Completion.Event.Result] = []

                let drained = completion.drain { event in
                    receivedTokens.append(event.token)
                    receivedResults.append(event.result)
                }

                #expect(drained == 1)
                #expect(receivedTokens.count == 1)
                #expect(receivedTokens[0] == 42)

                let isSuccess = receivedResults[0].isSuccess
                #expect(isSuccess)
                let value = receivedResults[0].value
                #expect(value == 0)

                completion.close()
            }

            @Test func `drain returns correct event count`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                let sub1 = POSIX.Kernel.Completion.Submission(opcode: .noOperation, token: .init(1))
                let sub2 = POSIX.Kernel.Completion.Submission(opcode: .noOperation, token: .init(2))
                let sub3 = POSIX.Kernel.Completion.Submission(opcode: .noOperation, token: .init(3))

                try completion.submit(sub1)
                try completion.submit(sub2)
                try completion.submit(sub3)

                let flushed = try completion.flush()
                #expect(flushed == 3)

                var receivedTokens: Set<UInt64> = []

                let drained = completion.drain { event in
                    receivedTokens.insert(event.token.underlying)
                }

                #expect(drained == 3)
                #expect(receivedTokens.count == 3)
                #expect(receivedTokens.contains(1))
                #expect(receivedTokens.contains(2))
                #expect(receivedTokens.contains(3))

                completion.close()
            }

            @Test func `submission with drain flag round-trips through submit flush drain`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                let plain = POSIX.Kernel.Completion.Submission(opcode: .noOperation, token: .init(10))
                let drained = POSIX.Kernel.Completion.Submission(
                    opcode: .noOperation,
                    token: .init(11),
                    flags: .drain
                )

                try completion.submit(plain)
                try completion.submit(drained)

                let flushed = try completion.flush()
                #expect(flushed == 2)

                var receivedTokens: Set<UInt64> = []
                var count = 0
                for _ in 0..<100_000 where count < 2 {
                    completion.drain { event in
                        count += 1
                        receivedTokens.insert(event.token.underlying)
                    }
                    if count < 2 { POSIX.Kernel.Thread.yield() }
                }

                #expect(count == 2)
                #expect(receivedTokens == [10, 11])

                completion.close()
            }

            @Test func `a token of the driver's own range is refused`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                #expect(throws: POSIX.Kernel.Completion.Error.platform(.EINVAL)) {
                    try completion.submit(.init(opcode: .noOperation, token: .init(1 << 63)))
                }
                try completion.submit(.init(opcode: .noOperation, token: .init(1 << 63 - 1)))
                let flushed = try completion.flush()
                #expect(flushed == 1)
                completion.close()
            }

            @Test func `a length the ring cannot hold is refused and queues nothing`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let length = Memory.Address.Count(UInt(UInt32.max) + 1)
                let opcodes: [POSIX.Kernel.Completion.Submission.Opcode] = [
                    .read(address: 4096, length: length, offset: nil),
                    .write(address: 4096, length: length, offset: nil),
                    .send(address: 4096, length: length),
                    .receive(address: 4096, length: length),
                ]
                for opcode in opcodes {
                    #expect(throws: POSIX.Kernel.Completion.Error.platform(.EINVAL)) {
                        try completion.submit(.init(opcode: opcode, token: .init(1)))
                    }
                }
                let flushed = try completion.flush()
                #expect(flushed == .zero)
                completion.close()
            }

            @Test func `the null address is refused and queues nothing`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let opcodes: [POSIX.Kernel.Completion.Submission.Opcode] = [
                    .read(address: 0, length: 1, offset: nil),
                    .write(address: 0, length: 1, offset: nil),
                    .send(address: 0, length: 1),
                    .receive(address: 0, length: 1),
                    .connect(address: 0, length: 1),
                ]
                for opcode in opcodes {
                    #expect(throws: POSIX.Kernel.Completion.Error.platform(.EFAULT)) {
                        try completion.submit(.init(opcode: opcode, token: .init(1)))
                    }
                }
                let flushed = try completion.flush()
                #expect(flushed == .zero)
                completion.close()
            }

            @Test func `a ring of no entries or of too many is refused`() throws {
                let counts: [UInt] = [0, UInt(UInt32.max), UInt(UInt32.max) + 1]
                for count in counts {
                    #expect(throws: POSIX.Kernel.Completion.Error.platform(.EINVAL)) {
                        _ = try POSIX.Kernel.Completion.iouring(entries: .init(_unchecked: Cardinal(count)))
                    }
                }
            }

            @Test(.timeLimit(.minutes(1))) func `a ring asked for one entry takes a submission and waits for it`() throws {
                let completion = try POSIX.Kernel.Completion.iouring(entries: .init(_unchecked: Cardinal.one))
                try completion.submit(.init(opcode: .noOperation, token: .init(7)))
                var token: POSIX.Kernel.Completion.Token?
                let deadline = Clock.Continuous.Deadline.after(.seconds(30), from: Clock.Continuous.now)
                while token == nil {
                    _ = try completion.wait(until: deadline) { event in token = event.token }
                }
                #expect(token == .init(7))
                completion.close()
            }

            @Test func `close tears down without error`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                completion.close()

            }
        }
    }

#endif
