#if os(Linux)

    import Testing
    import Kernel_Test_Support
    import Linux_Kernel
    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Completion
    @_spi(Syscall) @testable import Kernel_Event
    @_spi(Syscall) @testable import Kernel_Thread

    enum `Kernel.Completion.Wait Tests` {}

    extension `Kernel.Completion.Wait Tests` {
        @Suite(.serialized, .enabled(if: Linux.Kernel.IO.Uring.isSupported))
        struct `IOUring Wait Tests` {

            @Test(.timeLimit(.minutes(1))) func `a wait ends at its deadline`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                let start = Clock.Continuous.now
                let deadline = Clock.Continuous.Deadline.after(.milliseconds(50), from: start)
                var events = 0
                let end = try completion.wait(until: deadline) { _ in events += 1 }

                #expect(end == .deadline)
                #expect(events == 0)
                #expect(Clock.Continuous.now.offset - start.offset >= .milliseconds(50))

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a wait whose deadline is past ends at once, each time`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
                let first = try completion.wait(until: deadline) { _ in }
                let second = try completion.wait(until: deadline) { _ in }

                #expect(first == .deadline)
                #expect(second == .deadline)

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a wakeup from another thread ends a wait`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let wakeup = completion.wakeup

                let handle = try POSIX.Kernel.Thread.spawn {
                    wakeup.wake()
                }
                var events = 0
                let end = try completion.wait { _ in events += 1 }
                try handle.join()

                #expect(end == .wakeup)
                #expect(events == 0)

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `each wakeup ends one wait and none is left over`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                completion.wakeup.wake()
                let first = try completion.wait { _ in }
                completion.wakeup.wake()
                let second = try completion.wait { _ in }
                let deadline = Clock.Continuous.Deadline.after(.milliseconds(20), from: Clock.Continuous.now)
                let third = try completion.wait(until: deadline) { _ in }

                #expect(first == .wakeup)
                #expect(second == .wakeup)
                #expect(third == .deadline)

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a wait submits what is queued and ends with its completions`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                try completion.submit(.init(opcode: .noOperation, token: .init(1)))
                try completion.submit(.init(opcode: .noOperation, token: .init(2)))

                var tokens: Set<UInt64> = []
                let end = try completion.wait { event in tokens.insert(event.token.underlying) }

                #expect(end == .completions)
                #expect(tokens == [1, 2])

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `an operation with a linked timeout ends with the timeout error`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let pipe = try POSIX.Kernel.Event.Test.pipe()

                var byte: UInt8 = 0
                var results: [POSIX.Kernel.Completion.Event] = []
                var tokens: [UInt64] = []
                try withUnsafeMutableBytes(of: &byte) { buffer in
                    guard let base = buffer.baseAddress else { return }
                    let submission = POSIX.Kernel.Completion.Submission(
                        opcode: .read(address: unsafe Memory.Address(base), length: 1, offset: nil),
                        token: .init(7),
                        timeout: .milliseconds(20)
                    )
                    try completion.submit(submission, target: pipe.read)

                    while results.isEmpty {
                        _ = try completion.wait { event in
                            tokens.append(event.token.underlying)
                            results.append(event)
                        }
                    }
                }

                #expect(tokens == [7])
                #expect(results.first?.timeout == POSIX.Kernel.Completion.Event.Timeout())
                #expect(results.first?.result.isSuccess == false)

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `an operation that ends before its linked timeout keeps its own result`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                try completion.submit(.init(opcode: .noOperation, token: .init(9), timeout: .seconds(30)))

                var results: [POSIX.Kernel.Completion.Event] = []
                while results.isEmpty {
                    _ = try completion.wait { event in results.append(event) }
                }
                completion.wakeup.wake()
                let end = try completion.wait { event in results.append(event) }

                #expect(results.count == 1)
                #expect(results.first?.result.isSuccess == true)
                #expect(results.first?.timeout == nil)
                #expect(end == .wakeup)

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `each turn enters the kernel once`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                var ends: [POSIX.Kernel.Completion.Wait.End] = []
                let before = completion.entries

                try completion.submit(.init(opcode: .noOperation, token: .init(1)))
                ends.append(try completion.wait { _ in })

                let far = Clock.Continuous.Deadline.after(.seconds(60), from: Clock.Continuous.now)
                completion.wakeup.wake()
                ends.append(try completion.wait(until: far) { _ in })

                let near = Clock.Continuous.Deadline.after(.milliseconds(20), from: Clock.Continuous.now)
                ends.append(try completion.wait(until: near) { _ in })

                ends.append(try completion.wait(until: near) { _ in })

                completion.wakeup.wake()
                ends.append(try completion.wait(until: far) { _ in })

                completion.wakeup.wake()
                ends.append(try completion.wait { _ in })

                let last = Clock.Continuous.Deadline.after(.milliseconds(20), from: Clock.Continuous.now)
                ends.append(try completion.wait(until: last) { _ in })

                #expect(ends == [.completions, .wakeup, .deadline, .deadline, .wakeup, .wakeup, .deadline])
                #expect(completion.entries - before == 7)

                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a wakeup still ends a wait on the notification`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let wakeup = completion.wakeup

                try completion.flush()
                let handle = try POSIX.Kernel.Thread.spawn {
                    wakeup.wake()
                }
                completion.notification?.wait()
                try handle.join()

                var events = 0
                let drained = completion.drain { _ in events += 1 }
                #expect(drained == .zero)
                #expect(events == 0)

                completion.close()
            }
        }
    }

#endif
