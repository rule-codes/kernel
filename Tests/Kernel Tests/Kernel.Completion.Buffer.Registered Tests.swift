#if os(Linux)

    import Testing
    import Synchronization
    import Kernel_Test_Support
    import Linux_Kernel
    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Completion

    enum `Kernel.Completion.Buffer.Registered Tests` {}

    extension `Kernel.Completion.Buffer.Registered Tests` {
        @Suite(.serialized, .enabled(if: Linux.Kernel.IO.Uring.isSupported))
        struct `IOUring Registered Buffer Tests` {

            private final class Held: Sendable {
                // SAFETY: a Mutex: the holder is shared and drops a noncopyable set once; neither an atomic nor single ownership can express that.
                private let buffers: Mutex<POSIX.Kernel.Completion.Buffer.Registered?>

                init(_ buffers: consuming POSIX.Kernel.Completion.Buffer.Registered) {
                    self.buffers = Mutex(buffers)
                }

                @discardableResult
                func release() -> Memory.Pool.Count? {
                    buffers.withLock { buffers in
                        let capacity = buffers?.capacity
                        buffers = nil
                        return capacity
                    }
                }
            }

            private static func result(
                of completion: borrowing POSIX.Kernel.Completion,
                token: POSIX.Kernel.Completion.Token
            ) throws -> POSIX.Kernel.Completion.Event.Result {
                var result: POSIX.Kernel.Completion.Event.Result?
                while result == nil {
                    _ = try completion.wait { event in
                        if event.token == token { result = event.result }
                    }
                }
                return try #require(result)
            }

            @Test func `the io_uring completion has registered buffers`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                #expect(completion.capabilities.buffers.registered)
                completion.close()
            }

            @Test func `slots are page-aligned and as large as a page at least`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                var buffers = try completion.register(slots: 3, size: 100)

                let page = Memory.Page.size
                #expect(buffers.capacity == 3)
                #expect(Int(bitPattern: buffers.size) == Int(bitPattern: page))

                let first = try buffers.allocate()
                let second = try buffers.allocate()
                #expect(first != second)
                #expect(try page.alignment.isAligned(UInt(bitPattern: unsafe buffers.pointer(at: first))))
                #expect(try page.alignment.isAligned(UInt(bitPattern: unsafe buffers.pointer(at: second))))
                let count = try buffers.span(at: first).count
                #expect(count == Int(bitPattern: buffers.size))

                try buffers.deallocate(at: first)
                #expect(throws: Memory.Pool.Error.doubleFree) {
                    try buffers.deallocate(at: first)
                }

                _ = consume buffers
                completion.close()
            }

            @Test func `a file is written and read through registered slots`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                var buffers = try completion.register(slots: 2, size: 4096)
                let file = try POSIX.Kernel.File.Test.temporary(prefix: "registered-slots")
                defer { POSIX.Kernel.File.Test.delete(file) }

                let outgoing = try buffers.allocate()
                let incoming = try buffers.allocate()
                let message: [Byte] = Array("registered".utf8).map { Byte($0) }

                do {
                    var storage = try buffers.mutableSpan(at: outgoing)
                    for index in message.indices {
                        storage[index] = message[index]
                    }
                }

                try completion.submit(
                    .init(
                        opcode: .registered(.write(slot: outgoing, length: .init(UInt(message.count)), offset: .zero)),
                        token: .init(1)
                    ),
                    target: file.descriptor
                )
                let written = try Self.result(of: completion, token: .init(1))
                #expect(written.value == Int32(message.count))

                try completion.submit(
                    .init(
                        opcode: .registered(.read(slot: incoming, length: buffers.size, offset: .zero)),
                        token: .init(2)
                    ),
                    target: file.descriptor
                )
                let read = try Self.result(of: completion, token: .init(2))
                #expect(read.value == Int32(message.count))

                var received: [Byte] = []
                do {
                    let span = try buffers.span(at: incoming)
                    for index in message.indices {
                        received.append(span[index])
                    }
                }
                #expect(received == message)

                _ = consume buffers
                completion.close()
            }

            @Test func `a slot that does not exist gives a typed error`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let file = try POSIX.Kernel.File.Test.temporary(prefix: "registered-missing")
                defer { POSIX.Kernel.File.Test.delete(file) }

                #expect(throws: POSIX.Kernel.Completion.Error.invalidSlot) {
                    try completion.submit(
                        .init(opcode: .registered(.read(slot: .zero, length: .init(UInt(8)), offset: .zero)), token: .init(1)),
                        target: file.descriptor
                    )
                }

                let buffers = try completion.register(slots: 2, size: 4096)
                #expect(throws: POSIX.Kernel.Completion.Error.invalidSlot) {
                    try completion.submit(
                        .init(opcode: .registered(.write(slot: 2, length: .init(UInt(8)), offset: .zero)), token: .init(2)),
                        target: file.descriptor
                    )
                }

                _ = consume buffers
                #expect(throws: POSIX.Kernel.Completion.Error.invalidSlot) {
                    try completion.submit(
                        .init(opcode: .registered(.read(slot: .zero, length: .init(UInt(8)), offset: .zero)), token: .init(3)),
                        target: file.descriptor
                    )
                }
                completion.close()
            }

            @Test func `a set ends its registration when it is consumed`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()

                let first = try completion.register(slots: 1, size: 4096)
                #expect(throws: POSIX.Kernel.Completion.Error.platform(.EBUSY)) {
                    _ = try completion.register(slots: 1, size: 4096)
                }
                _ = consume first

                let second = try completion.register(slots: 4, size: 4096)
                #expect(second.capacity == 4)
                _ = consume second
                completion.close()
            }

            @Test(.timeLimit(.minutes(1))) func `sets ended from two tasks at once end their registrations`() async throws {
                let first = try POSIX.Kernel.Completion.iouring()
                let second = try POSIX.Kernel.Completion.iouring()

                for round in 0..<200 {
                    let held = [
                        Held(try first.register(slots: 2, size: 4096)),
                        Held(try second.register(slots: 2, size: 4096)),
                    ]
                    try await withThrowingTaskGroup(of: Void.self) { group in
                        for set in held {
                            group.addTask { set.release() }
                        }
                        let token = POSIX.Kernel.Completion.Token(UInt64(round) + 1)
                        try first.submit(.init(opcode: .noOperation, token: token))
                        try second.submit(.init(opcode: .noOperation, token: token))
                        let results = (try Self.result(of: first, token: token), try Self.result(of: second, token: token))
                        #expect(results.0.value == 0, "round \(round)")
                        #expect(results.1.value == 0, "round \(round)")
                        try await group.waitForAll()
                    }
                }

                first.close()
                second.close()
            }

            @Test(.timeLimit(.minutes(1))) func `a set may end after its completion`() async throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                let held = Held(try completion.register(slots: 2, size: 4096))
                completion.close()
                let capacity = await Task { held.release() }.value
                #expect(capacity == 2)
            }

            @Test(.timeLimit(.minutes(1))) func `a pointer to the first slot past the set stops the process`() async {
                await #expect(processExitsWith: .success) {
                    let completion = try POSIX.Kernel.Completion.iouring()
                    let buffers = try completion.register(slots: 2, size: 4096)
                    _ = unsafe buffers.pointer(at: 1)
                }
                await #expect(processExitsWith: .failure) {
                    let completion = try POSIX.Kernel.Completion.iouring()
                    let buffers = try completion.register(slots: 2, size: 4096)
                    _ = unsafe buffers.pointer(at: 2)
                }
            }

            @Test func `a slot past the set has no bytes`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                var buffers = try completion.register(slots: 2, size: 4096)
                let last = try buffers.span(at: 1).count
                #expect(last == 4096)
                var refused: [POSIX.Kernel.Completion.Error] = []
                do throws(POSIX.Kernel.Completion.Error) { _ = try buffers.span(at: 2) } catch { refused.append(error) }
                do throws(POSIX.Kernel.Completion.Error) { _ = try buffers.mutableSpan(at: 2) } catch { refused.append(error) }
                #expect(refused == [.invalidSlot, .invalidSlot])
                _ = consume buffers
                completion.close()
            }

            @Test func `a set larger than memory is refused`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                for size in [UInt.max, UInt(Int.max) + 1, UInt(Int.max)] {
                    #expect(throws: POSIX.Kernel.Completion.Error.platform(.EINVAL)) {
                        _ = try completion.register(slots: 2, size: .init(size))
                    }
                }
                completion.close()
            }

            @Test func `a set of no slots is refused`() throws {
                let completion = try POSIX.Kernel.Completion.iouring()
                #expect(throws: POSIX.Kernel.Completion.Error.platform(.EINVAL)) {
                    _ = try completion.register(slots: .zero, size: 4096)
                }
                completion.close()
            }
        }
    }

#endif
