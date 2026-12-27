#if os(Linux)

    import ISO_9945_C_Library
    import Kernel_Test_Support
    import Linux_Kernel
    import Testing

    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Completion
    @_spi(Syscall) @testable import Kernel_Event
    @_spi(Syscall) @testable import Kernel_Thread

    @Suite(.enabled(if: Linux.Kernel.IO.Uring.isSupported))
    struct `Kernel.Completion.iouring Tests` {}

    extension `Kernel.Completion.iouring Tests` {

        static func event(
            of submission: Kernel.Completion.Submission,
            on completion: borrowing Kernel.Completion,
            target: borrowing Kernel.Descriptor
        ) throws -> Kernel.Completion.Event {
            try completion.submit(submission, target: target)
            var found: Kernel.Completion.Event?
            while found == nil {
                _ = try completion.wait { event in
                    if event.token == submission.token { found = event }
                }
            }
            return try #require(found)
        }

        static func after(_ duration: Duration) -> Clock.Continuous.Deadline {
            .after(duration, from: Clock.Continuous.now)
        }

        static func address(_ pointer: UnsafeMutableRawPointer) -> Memory.Address { unsafe Memory.Address(pointer) }

        @Test(.timeLimit(.minutes(1))) func `a file is written, synchronized and read at an offset`() throws {
            let completion = try Kernel.Completion.iouring()
            let file = try POSIX.Kernel.File.Test.temporary(prefix: "ring")
            defer { POSIX.Kernel.File.Test.delete(file) }
            let memory = UnsafeMutablePointer<UInt8>.allocate(capacity: 8)
            defer { unsafe memory.deallocate() }
            for index in 0..<4 { unsafe memory[index] = UInt8(index) + 10 }
            let base = unsafe Self.address(UnsafeMutableRawPointer(memory))
            let second = unsafe Self.address(UnsafeMutableRawPointer(memory + 4))

            let written = try Self.event(
                of: .init(opcode: .write(address: base, length: 4, offset: .init(2)), token: .init(1)),
                on: completion,
                target: file.descriptor
            )
            let synchronized = try Self.event(of: .init(opcode: .synchronize, token: .init(2)), on: completion, target: file.descriptor)
            let read = try Self.event(
                of: .init(opcode: .read(address: second, length: 4, offset: .init(3)), token: .init(3)),
                on: completion,
                target: file.descriptor
            )
            #expect(written.result.value == 4)
            #expect(synchronized.result.value == 0)
            #expect(read.result.value == 3)
            let copied = unsafe [memory[4], memory[5], memory[6]]
            #expect(copied == [11, 12, 13])
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a socket is connected, written and read through the ring`() throws {
            let completion = try Kernel.Completion.iouring()
            let listener = try Kernel.Socket.Create.create(domain: .inet, kind: .stream)
            try Kernel.Socket.Bind.bind(listener, address: Kernel.Socket.Address.IPv4.loopback(port: 0))
            try Kernel.Socket.Listen.listen(listener)
            let name = try Kernel.Socket.Name.local(listener)
            let port = try #require(name.address.ipv4?.port)

            var peer = sockaddr_in()
            peer.sin_family = sa_family_t(AF_INET)
            peer.sin_port = in_port_t(bigEndian: port.rawValue)
            peer.sin_addr.s_addr = in_addr_t(0x7F00_0001).bigEndian
            let client = try Kernel.Socket.Create.create(domain: .inet, kind: .stream)
            let connected = try withUnsafeMutableBytes(of: &peer) { bytes in
                try Self.event(
                    of: .init(
                        opcode: .connect(address: unsafe Self.address(try #require(bytes.baseAddress)), length: .init(UInt(bytes.count))),
                        token: .init(1)
                    ),
                    on: completion,
                    target: client
                )
            }
            #expect(connected.result.value == 0)
            let accepted = try Kernel.Socket.Accept.accept(listener)

            var bytes: [UInt8] = [7, 8, 0, 0]
            try bytes.withUnsafeMutableBytes { buffer in
                let base = try unsafe #require(buffer.baseAddress)
                let sent = try Self.event(of: .init(opcode: .send(address: unsafe Self.address(base), length: 2), token: .init(2)), on: completion, target: client)
                let received = try Self.event(
                    of: .init(opcode: .receive(address: unsafe Self.address(base + 2), length: 2), token: .init(3)),
                    on: completion,
                    target: accepted.descriptor
                )
                #expect(sent.result.value == 2)
                #expect(received.result.value == 2)
            }
            #expect(bytes == [7, 8, 7, 8])
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a descriptor is closed through the ring`() async {
            await #expect(processExitsWith: .success) {
                let completion = try Kernel.Completion.iouring()
                let pipe = Kernel.Descriptor.Test.pipe()
                let writer = Kernel.Descriptor(_rawValue: pipe.write)
                let closed = try `Kernel.Completion.iouring Tests`.event(of: .init(opcode: .close, token: .init(1)), on: completion, target: writer)
                #expect(closed.result.value == 0)
                let wait = try Kernel.Event.Wait()
                #expect(try wait.wait(for: .read, on: Kernel.Descriptor(_rawValue: pipe.read), until: nil) == .ready([], .hangup))
                exit(0)
            }
        }

        @Test(.timeLimit(.minutes(1))) func `readiness is told for each interest`() throws {
            let completion = try Kernel.Completion.iouring()
            let ends = Kernel.Descriptor.Test.pair()
            let first = Kernel.Descriptor(_rawValue: ends.first)

            let writable = try Self.event(of: .init(opcode: .readiness(events: .write), token: .init(1)), on: completion, target: first)
            #expect(writable.result.value == Int32(POLLOUT))

            Kernel.Descriptor.Test.urge(ends.second)
            let urgent = try Self.event(of: .init(opcode: .readiness(events: .priority), token: .init(2)), on: completion, target: first)
            #expect(urgent.result.value == Int32(POLLPRI))
            completion.close()
            Kernel.Descriptor.Test.shut(ends.second)
        }

        @Test(.timeLimit(.minutes(1)), arguments: [Duration.zero, .milliseconds(-1)])
        func `a timeout that has passed ends its operation`(timeout: Duration) throws {
            let completion = try Kernel.Completion.iouring()
            let pipe = try Kernel.Event.Test.pipe()
            let ended = try Self.event(
                of: .init(opcode: .readiness(events: .read), token: .init(1), timeout: timeout),
                on: completion,
                target: pipe.read
            )
            #expect(ended.timeout != nil)
            #expect(ended.result.isSuccess == false)
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a linked operation with a timeout runs before the next`() throws {
            let completion = try Kernel.Completion.iouring()
            try completion.submit(.init(opcode: .noOperation, token: .init(1), timeout: .seconds(30), flags: .linked))
            try completion.submit(.init(opcode: .noOperation, token: .init(2)))
            var results: [UInt64: Int32?] = [:]
            while results.count < 2 {
                _ = try completion.wait { event in results[event.token.underlying] = event.result.value }
            }
            #expect(results == [1: 0, 2: 0])
            completion.close()
        }

        @Test(.timeLimit(.minutes(1)), arguments: [true, false])
        func `a failed operation with a timeout cancels the next only when linked`(linked: Bool) throws {
            let completion = try Kernel.Completion.iouring()
            let pipe = try Kernel.Event.Test.pipe()
            try completion.submit(
                .init(
                    opcode: .readiness(events: .read),
                    token: .init(1),
                    timeout: .seconds(30),
                    flags: linked ? [.fixedFile, .linked] : .fixedFile
                ),
                target: pipe.read
            )
            try completion.submit(.init(opcode: .noOperation, token: .init(2)))
            var results: [UInt64: Int32] = [:]
            while results.count < 2 {
                _ = try completion.wait { event in results[event.token.underlying] = event.result.rawValue }
            }
            #expect(results == [1: -EBADF, 2: linked ? -ECANCELED : 0])
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a wait without a deadline forgets the one before it`() throws {
            let completion = try Kernel.Completion.iouring()
            let wakeup = completion.wakeup
            wakeup.wake()
            #expect(try completion.wait(until: Self.after(.milliseconds(50))) { _ in } == .wakeup)
            let handle = try Kernel.Thread.spawn {
                _ = usleep(150_000)
                wakeup.wake()
            }
            #expect(try completion.wait { _ in } == .wakeup)
            try handle.join()
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a receive takes no more than it asks for and nothing from an ended supply`() throws {
            let completion = try Kernel.Completion.iouring()
            let ends = Kernel.Descriptor.Test.pair()
            let first = Kernel.Descriptor(_rawValue: ends.first)
            let second = Kernel.Descriptor(_rawValue: ends.second)
            _ = try Kernel.Socket.Send.send(second, from: [Byte(1), Byte(2), Byte(3)].span)
            let supply = try completion.provide(group: .init(3), count: 2, size: 64)
            let received = try Self.event(
                of: .init(opcode: .receive(address: 0, length: 2), token: .init(1), bufferGroup: .init(3), flags: .bufferSelect),
                on: completion,
                target: first
            )
            #expect(received.result.value == 2)
            _ = consume supply
            let refused = try Self.event(
                of: .init(opcode: .receive(address: 0, length: 2), token: .init(2), bufferGroup: .init(3), flags: .bufferSelect),
                on: completion,
                target: first
            )
            #expect(refused.result == .init(rawValue: -ENOBUFS))
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a read that selects a buffer needs a supply`() throws {
            let completion = try Kernel.Completion.iouring()
            let pipe = try Kernel.Event.Test.pipe()
            Kernel.Event.Test.write(pipe.write)
            let event = try Self.event(
                of: .init(opcode: .read(address: 4096, length: 1, offset: nil), token: .init(1), flags: .bufferSelect),
                on: completion,
                target: pipe.read
            )
            #expect(event.result == .init(rawValue: -ENOBUFS))
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `the driver's own operations cannot be cancelled`() throws {
            let completion = try Kernel.Completion.iouring()
            let targets: [UInt64] = [.max, .max - 1, 1 << 63]
            for target in targets {
                #expect(throws: Kernel.Completion.Error.platform(.EINVAL)) {
                    try completion.submit(.init(opcode: .cancel(target: .init(target)), token: .init(1)))
                }
            }
            let nothing = try Self.event(
                of: .init(opcode: .cancel(target: .init(1 << 63 - 1)), token: .init(2)),
                on: completion,
                target: Kernel.Descriptor.invalid
            )
            #expect(nothing.result == .init(rawValue: -ENOENT))
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `timeouts keep their own time however many came before`() throws {
            let completion = try Kernel.Completion.iouring(entries: 8)
            let pipe = try Kernel.Event.Test.pipe()
            for round in 0..<50 {
                try completion.submit(.init(opcode: .noOperation, token: .init(1), timeout: .seconds(30)))
                try completion.submit(.init(opcode: .readiness(events: .read), token: .init(2), timeout: .zero), target: pipe.read)
                var timeouts: [UInt64: Bool] = [:]
                while timeouts.count < 2 {
                    _ = try completion.wait { event in timeouts[event.token.underlying] = event.timeout != nil }
                }
                #expect(timeouts == [1: false, 2: true], "round \(round)")
            }
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a series that had an event is still told of its timeout`() throws {
            let completion = try Kernel.Completion.iouring()
            let ends = Kernel.Descriptor.Test.pair()
            let first = Kernel.Descriptor(_rawValue: ends.first)
            let second = Kernel.Descriptor(_rawValue: ends.second)
            let supply = try completion.provide(group: .init(4), count: 4, size: 64)
            _ = try Kernel.Socket.Send.send(second, from: [Byte(1)].span)
            try completion.submit(
                .init(
                    opcode: .receive(address: 0, length: 0),
                    token: .init(1),
                    bufferGroup: .init(4),
                    timeout: .milliseconds(100),
                    flags: [.multishot, .bufferSelect]
                ),
                target: first
            )
            var events: [Kernel.Completion.Event] = []
            while events.last?.flags.contains(.more) != false {
                _ = try completion.wait { events.append($0) }
            }
            #expect(events.first?.result.value == 1)
            #expect(events.map { $0.timeout != nil } == [false, true])
            _ = consume supply
            completion.close()
        }

        @Test func `closing closes the driver once`() {
            var closed = 0
            let completion = Kernel.Completion(
                driver: Kernel.Completion.Driver(
                    submit: { _, _ in },
                    flush: { .zero },
                    drain: { _ in .zero },
                    wait: { _, _ in .wakeup },
                    close: { closed += 1 }
                ),
                wakeup: Kernel.Wakeup.Channel(signal: {}),
                notification: nil,
                capabilities: .init()
            )
            completion.close()
            #expect(closed == 1)
        }

        @Test(.timeLimit(.minutes(1))) func `a cancelled operation with a timeout is not told as timed out`() throws {
            let completion = try Kernel.Completion.iouring()
            let pipe = try Kernel.Event.Test.pipe()
            try completion.submit(.init(opcode: .readiness(events: .read), token: .init(1), timeout: .seconds(30)), target: pipe.read)
            try completion.flush()
            try completion.submit(.init(opcode: .cancel(target: .init(1)), token: .init(2)))
            var events: [UInt64: Kernel.Completion.Event] = [:]
            while events.count < 2 {
                _ = try completion.wait { event in events[event.token.underlying] = event }
            }
            #expect(events[1]?.result == .init(rawValue: -ECANCELED))
            #expect(events[1]?.timeout == nil)
            #expect(events[2]?.result.value == 0)
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a fixed file that was not registered is a bad descriptor`() throws {
            let completion = try Kernel.Completion.iouring()
            let pipe = try Kernel.Event.Test.pipe()
            let event = try Self.event(
                of: .init(opcode: .readiness(events: .read), token: .init(1), flags: .fixedFile),
                on: completion,
                target: pipe.read
            )
            #expect(event.result == .init(rawValue: -EBADF))
            completion.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a full ring refuses a submission until it is flushed`() throws {
            let completion = try Kernel.Completion.iouring(entries: 8)
            var accepted = 0
            let refused = #expect(throws: Kernel.Completion.Error.self) {
                while accepted < 100 {
                    try completion.submit(.init(opcode: .noOperation, token: .init(UInt64(accepted))))
                    accepted += 1
                }
            }
            #expect(refused == .submissionQueueFull)
            #expect(accepted == 6)
            let flushed = try completion.flush()
            #expect(flushed == 6)
            #expect(throws: Never.self) { try completion.submit(.init(opcode: .noOperation, token: .init(200))) }
            #expect(throws: Kernel.Completion.Error.submissionQueueFull) {
                for token in 0..<5 {
                    try completion.submit(.init(opcode: .noOperation, token: .init(UInt64(token)), timeout: .seconds(1)))
                }
            }
            completion.close()
        }

        @Test func `nothing queued flushes nothing`() throws {
            let completion = try Kernel.Completion.iouring()
            try completion.flush()
            let before = completion.entries
            let flushed = try completion.flush()
            #expect(flushed == .zero)
            #expect(completion.entries == before)
            completion.close()
        }

        @Test func `sets and supplies the ring cannot hold are refused`() throws {
            let completion = try Kernel.Completion.iouring()
            #expect(throws: Kernel.Completion.Error.platform(.EINVAL)) {
                _ = try completion.register(slots: .init(UInt(UInt16.max) + 1), size: 1)
            }
            let supplies: [(count: UInt, size: UInt)] = [(0, 64), (65536, 64), (2, 0), (2, UInt(UInt32.max) + 1)]
            for supply in supplies {
                #expect(throws: Kernel.Completion.Error.platform(.EINVAL)) {
                    _ = try completion.provide(group: .init(1), count: .init(supply.count), size: .init(supply.size))
                }
            }
            completion.close()
        }

        @Test func `an event without a buffer takes nothing from a supply`() throws {
            let completion = try Kernel.Completion.iouring()
            let supply = try completion.provide(group: .init(1), count: 2, size: 64)
            for event in [
                Kernel.Completion.Event(token: .init(1), result: .init(rawValue: 1)),
                Kernel.Completion.Event(token: .init(1), result: .init(rawValue: -EIO), buffer: .init(0)),
            ] {
                let isTaken = try supply.take(event) != nil
                #expect(!isTaken)
            }
            _ = consume supply
            completion.close()
        }

        @Test func `a process without descriptors left gets no ring`() async {
            await #expect(processExitsWith: .success) {
                for free in 0...2 {
                    let failure = Kernel.Descriptor.Test.failure(free: free) { () throws(Kernel.Completion.Error) in
                        _ = try Kernel.Completion.iouring()
                    }
                    #expect(failure == .platform(.EMFILE))
                }
            }
        }

        @Test func `a ring whose descriptor became another file gives the code of each call`() async {
            await #expect(processExitsWith: .success) {
                let completion = try Kernel.Completion.iouring()
                let numbers = Kernel.Descriptor.Test.numbers(of: "io_uring")
                let supply = try completion.provide(group: .init(1), count: 2, size: 64)
                for number in numbers { Kernel.Descriptor.Test.replace(number) }
                _ = consume supply
                #expect(throws: Kernel.Completion.Error.platform(.posix(EOPNOTSUPP))) { try completion.flush() }
                #expect(throws: Kernel.Completion.Error.platform(.posix(EOPNOTSUPP))) {
                    _ = try completion.provide(group: .init(1), count: 2, size: 64)
                }
                #expect(throws: Kernel.Completion.Error.platform(.posix(EOPNOTSUPP))) { _ = try completion.register(slots: 1, size: 1) }
            }
        }

        @Test(.timeLimit(.minutes(1))) func `a signal leaves a wait going to its deadline`() async {
            await #expect(processExitsWith: .success) {
                let completion = try Kernel.Completion.iouring()
                try Kernel.Descriptor.Test.interrupted { () throws in
                    let deadline = `Kernel.Completion.iouring Tests`.after(.milliseconds(50))
                    let end = try completion.wait(until: deadline) { _ in }
                    #expect(end == .deadline)
                    #expect(deadline.remaining(at: Clock.Continuous.now) == .zero)
                }
            }
        }

        @Test(.timeLimit(.minutes(1))) func `a notification waits for a count that is not there yet`() throws {
            let event = try Linux.Kernel.Event.Descriptor.create(flags: .cloexec | .nonblock)
            let descriptor = event.descriptor._rawValue
            let notification = Kernel.Completion.Notification(descriptor: Kernel.Descriptor(consume event))
            let handle = try Kernel.Thread.spawn {
                _ = usleep(20_000)
                Kernel.Descriptor.Test.count(descriptor)
            }
            notification.wait()
            try handle.join()
        }
    }

#endif
