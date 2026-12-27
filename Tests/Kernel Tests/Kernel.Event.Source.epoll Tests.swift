#if os(Linux)

    import ISO_9945_C_Library
    import Kernel_Test_Support
    import Testing

    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Event

    @Suite struct `Kernel.Event.Source.epoll Tests` {}

    extension `Kernel.Event.Source.epoll Tests` {

        static func after(_ duration: Duration) -> Clock.Continuous.Deadline {
            .after(duration, from: Clock.Continuous.now)
        }

        static func isLeft(_ deadline: Clock.Continuous.Deadline) -> Bool {
            deadline.remaining(at: Clock.Continuous.now) != .zero
        }

        @Test(.timeLimit(.minutes(1))) func `a wakeup ends a poll before its deadline and reports no event`() throws {
            let source = try Kernel.Event.Source.epoll()
            source.wakeup.wake()
            let deadline = Self.after(.seconds(30))
            var events = [Kernel.Event](repeating: .empty, count: 4)
            #expect(try source.poll(deadline: deadline, into: &events) == .zero)
            #expect(Self.isLeft(deadline))
            source.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a poll without room answers at once`() throws {
            let source = try Kernel.Event.Source.epoll()
            var none: [Kernel.Event] = []
            #expect(try source.poll(deadline: nil, into: &none) == .zero)
            source.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a source reports up to its own maximum at a time`() throws {
            let source = try Kernel.Event.Source.epoll(maximum: 2)
            let pipes = (0..<3).map { _ in Kernel.Descriptor.Test.pipe() }
            var ids: Swift.Set<Kernel.Event.ID> = []
            for pipe in pipes {
                ids.insert(try source.register(descriptor: Kernel.Descriptor(_rawValue: pipe.write), interest: .write, trigger: .edge))
            }
            var reported: Swift.Set<Kernel.Event.ID> = []
            var events = [Kernel.Event](repeating: .empty, count: 2)
            #expect(try source.poll(deadline: Self.after(.seconds(30)), into: &events) == 2)
            for event in events { reported.insert(event.id) }
            #expect(try source.poll(deadline: Self.after(.seconds(30)), into: &events) == 1)
            reported.insert(events[0].id)
            #expect(reported == ids)
            source.close()
            for pipe in pipes { Kernel.Descriptor.Test.shut(pipe.read) }
        }

        @Test(.timeLimit(.minutes(1))) func `a closed end is told to the other end`() throws {
            let first = Kernel.Descriptor.Test.pipe()
            let second = Kernel.Descriptor.Test.pipe()
            Kernel.Descriptor.Test.shut(first.write)
            Kernel.Descriptor.Test.shut(second.read)

            let source = try Kernel.Event.Source.epoll()
            let reader = try source.register(descriptor: Kernel.Descriptor(_rawValue: first.read), interest: .read, trigger: .edge)
            let writer = try source.register(descriptor: Kernel.Descriptor(_rawValue: second.write), interest: .write, trigger: .edge)
            var events = [Kernel.Event](repeating: .empty, count: 4)
            let count = try source.poll(deadline: Self.after(.seconds(30)), into: &events)
            #expect(count == 2)
            #expect(events.contains(Kernel.Event(id: reader, interest: [], flags: .hangup)))
            #expect(events.contains(Kernel.Event(id: writer, interest: .write, flags: .error)))
            source.close()
        }

        @Test(.timeLimit(.minutes(1))) func `a wait tells of a closed end`() throws {
            let pipe = Kernel.Descriptor.Test.pipe()
            Kernel.Descriptor.Test.shut(pipe.write)
            let reader = Kernel.Descriptor(_rawValue: pipe.read)
            let wait = try Kernel.Event.Wait()
            #expect(try wait.wait(for: .read, on: reader, until: Self.after(.seconds(30))) == .ready([], .hangup))
        }

        @Test(.timeLimit(.minutes(1))) func `a one shot registration is told once for each arm`() throws {
            let pipe = try Kernel.Event.Test.pipe()
            let source = try Kernel.Event.Source.epoll()
            let id = try source.register(descriptor: try Kernel.Descriptor.Duplicate.duplicate(pipe.read), interest: .read)
            var events = [Kernel.Event](repeating: .empty, count: 1)
            for _ in 0..<2 {
                try source.arm(id: id, interest: .read)
                Kernel.Event.Test.write(pipe.write)
                #expect(try source.poll(deadline: Self.after(.seconds(30)), into: &events) == 1)
                Kernel.Event.Test.write(pipe.write)
                #expect(try source.poll(deadline: Self.after(.milliseconds(50)), into: &events) == .zero)
            }
            source.close()
        }

        @Test(.timeLimit(.minutes(1)), arguments: [Duration.zero, .nanoseconds(1), .seconds(-1), .milliseconds(1)])
        func `a timer fires for an instant long past`(offset: Duration) throws {
            let source = try Kernel.Event.Source.epoll()
            let id = try source.timer()
            try source.arm(id: id, at: Clock.Continuous.Instant(offset: offset))
            var events = [Kernel.Event](repeating: .empty, count: 1)
            #expect(try source.poll(deadline: Self.after(.seconds(30)), into: &events) == 1)
            #expect(events == [Kernel.Event(id: id, interest: .timer)])
            source.close()
        }

        @Test(.timeLimit(.minutes(1))) func `urgent data is reported as priority`() throws {
            let ends = Kernel.Descriptor.Test.pair()
            let source = try Kernel.Event.Source.epoll()
            let id = try source.register(descriptor: Kernel.Descriptor(_rawValue: ends.first), interest: .priority, trigger: .edge)
            Kernel.Descriptor.Test.urge(ends.second)

            var events = [Kernel.Event](repeating: .empty, count: 1)
            #expect(try source.poll(deadline: Self.after(.seconds(30)), into: &events) == 1)
            #expect(events[0] == Kernel.Event(id: id, interest: .priority))
            source.close()
            Kernel.Descriptor.Test.shut(ends.second)
        }

        @Test func `a regular file cannot be watched`() throws {
            let file = try POSIX.Kernel.File.Test.temporary(prefix: "unwatched")
            defer { POSIX.Kernel.File.Test.delete(file) }
            let source = try Kernel.Event.Source.epoll()
            #expect(throws: Kernel.Event.Driver.Error.platform(.EPERM)) {
                _ = try source.register(lent: file.descriptor, interest: .read)
            }
            let wait = try Kernel.Event.Wait()
            #expect(throws: Kernel.Event.Driver.Error.platform(.EPERM)) {
                _ = try wait.wait(for: .read, on: file.descriptor, until: nil)
            }
            source.close()
        }

        @Test func `a lent registration is changed and ended with its own descriptor`() throws {
            let file = try POSIX.Kernel.File.Test.temporary(prefix: "unwatched")
            defer { POSIX.Kernel.File.Test.delete(file) }
            let own = try Kernel.Event.Test.pipe()
            let other = try Kernel.Event.Test.pipe()
            let source = try Kernel.Event.Source.epoll()
            let first = try source.register(lent: own.read, interest: .read)
            #expect(throws: Kernel.Event.Driver.Error.platform(.ENOENT)) {
                try source.modify(id: first, interest: .read, lent: other.read)
            }
            #expect(throws: Kernel.Event.Driver.Error.platform(.EPERM)) {
                try source.deregister(id: first, lent: file.descriptor)
            }
            let second = try source.register(lent: other.read, interest: .read)
            try source.deregister(id: second, lent: other.write)
            source.close()
        }

        @Test func `a registration whose descriptor became another file cannot be armed`() async {
            await #expect(processExitsWith: .success) {
                let pipe = Kernel.Descriptor.Test.pipe()
                let source = try Kernel.Event.Source.epoll()
                let id = try source.register(descriptor: Kernel.Descriptor(_rawValue: pipe.read), interest: .read)
                Kernel.Descriptor.Test.replace(pipe.read)
                #expect(throws: Kernel.Event.Driver.Error.platform(.EPERM)) { try source.arm(id: id, interest: .read) }
                #expect(throws: Kernel.Event.Driver.Error.platform(.EPERM)) { try source.modify(id: id, interest: .write) }
                #expect(throws: Kernel.Event.Driver.Error.platform(.EPERM)) { try source.deregister(id: id) }
            }
        }

        @Test func `a process without descriptors left gets the code of the call that failed`() async {
            await #expect(processExitsWith: .success) {
                let source = try Kernel.Event.Source.epoll()
                for free in 0...1 {
                    let made = Kernel.Descriptor.Test.failure(free: free) { () throws(Kernel.Event.Driver.Error) in
                        _ = try Kernel.Event.Source.epoll()
                    }
                    let waited = Kernel.Descriptor.Test.failure(free: free) { () throws(Kernel.Event.Driver.Error) in
                        _ = try Kernel.Event.Wait()
                    }
                    #expect(made == .platform(.EMFILE))
                    #expect(waited == .platform(.EMFILE))
                }
                let timed = Kernel.Descriptor.Test.failure(free: 0) { () throws(Kernel.Event.Driver.Error) in
                    _ = try source.timer()
                }
                #expect(timed == .platform(.EMFILE))
                source.close()
            }
        }

        @Test func `a source whose descriptors became other files gives the code of each call`() async {
            await #expect(processExitsWith: .success) {
                let source = try Kernel.Event.Source.epoll()
                let pipe = try Kernel.Event.Test.pipe()
                let others = Kernel.Descriptor.Test.numbers(of: "timerfd")
                let timer = try source.timer()
                let numbers = Kernel.Descriptor.Test.numbers(of: "timerfd").filter { !others.contains($0) }
                for number in numbers { Kernel.Descriptor.Test.replace(number) }
                for _ in 0..<2 {
                    #expect(throws: Kernel.Event.Driver.Error.platform(.EINVAL)) {
                        try source.arm(id: timer, at: Clock.Continuous.now)
                    }
                    #expect(throws: Kernel.Event.Driver.Error.platform(.EINVAL)) { try source.disarm(id: timer) }
                }

                let second = try source.timer()
                Kernel.Descriptor.Test.replace(source.rawDescriptor)
                var events = [Kernel.Event](repeating: .empty, count: 1)
                #expect(throws: Kernel.Event.Driver.Error.platform(.EINVAL)) {
                    _ = try source.poll(deadline: nil, into: &events)
                }
                #expect(throws: Kernel.Event.Driver.Error.platform(.EINVAL)) { _ = try source.timer() }
                #expect(throws: Kernel.Event.Driver.Error.platform(.EINVAL)) { try source.deregister(id: second) }
                #expect(throws: Kernel.Event.Driver.Error.platform(.EINVAL)) {
                    _ = try source.register(lent: pipe.read, interest: .read)
                }
            }
        }

        @Test(.timeLimit(.minutes(1))) func `a signal ends a poll without an event and leaves a wait going`() async {
            await #expect(processExitsWith: .success) {
                let source = try Kernel.Event.Source.epoll()
                let wait = try Kernel.Event.Wait()
                let pipe = try Kernel.Event.Test.pipe()
                try Kernel.Descriptor.Test.interrupted { () throws in
                    var events = [Kernel.Event](repeating: .empty, count: 1)
                    let far = `Kernel.Event.Source.epoll Tests`.after(.seconds(30))
                    #expect(try source.poll(deadline: far, into: &events) == .zero)
                    #expect(`Kernel.Event.Source.epoll Tests`.isLeft(far))

                    let near = `Kernel.Event.Source.epoll Tests`.after(.milliseconds(50))
                    #expect(try wait.wait(for: .read, on: pipe.read, until: near) == .expired)
                    #expect(!`Kernel.Event.Source.epoll Tests`.isLeft(near))
                }
            }
        }

        @Test func `a process that does not exist has no descriptor`() {
            #expect(throws: Kernel.Process.Descriptor.Error.create(.ESRCH)) {
                _ = try Kernel.Process.Descriptor.create(pid: .init(Int32.max))
            }
        }
    }

#endif
