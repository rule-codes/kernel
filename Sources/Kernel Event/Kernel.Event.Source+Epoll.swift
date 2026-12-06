#if !os(Windows)
    #if os(Linux)

        import Cardinal
        import Linux_Kernel

        private typealias RawEvent = Linux.Kernel.Event.Poll.Event

        extension POSIX.Kernel.Event.Driver.Error {
            init(_ epollError: Linux.Kernel.Event.Poll.Error) {
                switch epollError {
                case .create(let code): self = .platform(code)
                case .ctl(let code): self = .platform(code)
                case .wait(let code): self = .platform(code)
                case .interrupted: self = .platform(.EINTR)
                }
            }

            init(_ eventfdError: Linux.Kernel.Event.Descriptor.Error) {
                switch eventfdError {
                case .create(let code): self = .platform(code)
                case .read(let code): self = .platform(code)
                case .write(let code): self = .platform(code)
                case .wouldBlock: self = .platform(.EAGAIN)
                }
            }
        }

        extension POSIX.Kernel.Event.ID {

            init?(pollData: Linux.Kernel.Event.Poll.Data) {
                guard pollData != .zero else { return nil }
                self = pollData.map { UInt(truncatingIfNeeded: $0) }.retag(POSIX.Kernel.Event.self)
            }
        }

        extension Linux.Kernel.Event.Poll.Data {

            init(registrationID id: POSIX.Kernel.Event.ID) {
                self = id.map { UInt64($0) }.retag(Linux.Kernel.Event.Poll.self)
            }
        }

        extension Linux.Kernel.Event.Interest {

            fileprivate init(_ interest: POSIX.Kernel.Event.Interest) {
                var projected: Self = []
                if interest.contains(.read) { projected.insert(.read) }
                if interest.contains(.write) { projected.insert(.write) }
                if interest.contains(.priority) { projected.insert(.priority) }
                self = projected
            }
        }

        extension POSIX.Kernel.Event.Source {

            fileprivate static func events(
                oneShot interest: POSIX.Kernel.Event.Interest
            ) -> Linux.Kernel.Event.Poll.Events {
                var events = Linux.Kernel.Event.Poll.Events(
                    interest: Linux.Kernel.Event.Interest(interest)
                )
                events.insert(.et)
                events.insert(.oneshot)
                return events
            }

            fileprivate static func normalize(
                _ events: Linux.Kernel.Event.Poll.Events
            ) -> (POSIX.Kernel.Event.Interest, POSIX.Kernel.Event.Options) {
                var interest: POSIX.Kernel.Event.Interest = []
                var flags: POSIX.Kernel.Event.Options = []
                if events.contains(.in) { interest.insert(.read) }
                if events.contains(.out) { interest.insert(.write) }
                if events.contains(.pri) { interest.insert(.priority) }
                if events.contains(.err) { flags.insert(.error) }
                if events.contains(.hup) { flags.insert(.hangup) }
                if events.contains(.rdhup) { flags.insert(.hangup(.read)) }
                return (interest, flags)
            }
        }

        extension POSIX.Kernel.Event.Source {

            @available(*, deprecated, message: "rewrite: epoll(maximum: POSIX.Kernel.Event.Count(UInt(clamping: $0)))")
            @_disfavoredOverload
            public static func epoll(
                maxEvents: Int
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
                try epoll(maximum: POSIX.Kernel.Event.Count(UInt(clamping: maxEvents)))
            }

            @available(*, deprecated, renamed: "epoll(maximum:)")
            public static func epoll(
                maxEvents count: POSIX.Kernel.Event.Count
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
                try epoll(maximum: count)
            }

            public static func epoll(
                maximum count: POSIX.Kernel.Event.Count = 256
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
                let maxEvents = Int(clamping: count)

                final class State {
                    let epoll: Linux.Kernel.Event.Poll

                    // SAFETY: only `close` writes it after init, and `Source.close()` consumes the source,
                    // so no `poll` or `wakeup` can run at the same time.
                    nonisolated(unsafe) var eventfd: Linux.Kernel.Event.Descriptor?
                    var rawEvents: [RawEvent]

                    init(
                        epoll: consuming Linux.Kernel.Event.Poll,
                        eventfd: consuming Linux.Kernel.Event.Descriptor,
                        maxEvents: Int
                    ) {
                        self.epoll = epoll
                        unsafe (self.eventfd = consume eventfd)
                        self.rawEvents = [RawEvent](
                            repeating: RawEvent(events: .init(rawValue: 0)),
                            count: maxEvents
                        )
                    }
                }

                var epoll: Linux.Kernel.Event.Poll
                do throws(Linux.Kernel.Event.Poll.Error) {
                    epoll = try Linux.Kernel.Event.Poll()
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                var eventfd: Linux.Kernel.Event.Descriptor
                do throws(Linux.Kernel.Event.Descriptor.Error) {
                    eventfd = try Linux.Kernel.Event.Descriptor.create(flags: .cloexec | .nonblock)
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                let wakeup: POSIX.Kernel.Wakeup.Channel
                do throws(Linux.Kernel.Event.Poll.Error) {
                    let signal = try epoll.wakeup(eventfd: eventfd)
                    wakeup = POSIX.Kernel.Wakeup.Channel(signal: signal)
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                let state = State(
                    epoll: consume epoll,
                    eventfd: consume eventfd,
                    maxEvents: maxEvents
                )

                let driver = POSIX.Kernel.Event.Driver(
                    add: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            id: POSIX.Kernel.Event.ID,
                            interest: POSIX.Kernel.Event.Interest
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let event = Linux.Kernel.Event.Poll.Event(
                            events: events(oneShot: interest),
                            data: .init(registrationID: id)
                        )
                        do throws(Linux.Kernel.Event.Poll.Error) {
                            try state.epoll.add(fd: fd, event: event)
                        } catch {
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }
                    },
                    modify: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            id: POSIX.Kernel.Event.ID,
                            _: POSIX.Kernel.Event.Interest,
                            new: POSIX.Kernel.Event.Interest
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let event = Linux.Kernel.Event.Poll.Event(
                            events: events(oneShot: new),
                            data: .init(registrationID: id)
                        )
                        do throws(Linux.Kernel.Event.Poll.Error) {
                            try state.epoll.modify(fd: fd, event: event)
                        } catch {
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }
                    },
                    remove: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            _: POSIX.Kernel.Event.ID,
                            _: POSIX.Kernel.Event.Interest
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        do throws(Linux.Kernel.Event.Poll.Error) {
                            try state.epoll.remove(fd: fd)
                        } catch {
                            if case .ctl(let code) = error,
                                code == .ENOENT || code == .EBADF
                            {
                                return
                            }
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }
                    },
                    arm: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            id: POSIX.Kernel.Event.ID,
                            interest: POSIX.Kernel.Event.Interest
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let event = Linux.Kernel.Event.Poll.Event(
                            events: events(oneShot: interest),
                            data: .init(registrationID: id)
                        )
                        do throws(Linux.Kernel.Event.Poll.Error) {
                            try state.epoll.modify(fd: fd, event: event)
                        } catch {
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }
                    },
                    poll: {
                        (
                            deadline: Clock.Continuous.Deadline?,
                            output: inout [POSIX.Kernel.Event]
                        ) throws(POSIX.Kernel.Event.Driver.Error) -> Int in

                        let timeout = deadline.flatMap { $0.remaining(at: Clock.Continuous.now) }

                        let requestCount = min(state.rawEvents.count, output.count)
                        guard requestCount > 0 else { return 0 }

                        let count: Int
                        do throws(Linux.Kernel.Event.Poll.Error) {
                            if requestCount == state.rawEvents.count {
                                count = Int(
                                    bitPattern: try state.epoll.poll(
                                        events: &state.rawEvents,
                                        timeout: timeout
                                    )
                                )
                            } else {
                                var scratch = Array(state.rawEvents[0..<requestCount])
                                count = Int(bitPattern: try state.epoll.poll(events: &scratch, timeout: timeout))
                                state.rawEvents.replaceSubrange(0..<requestCount, with: scratch)
                            }
                        } catch {
                            if case .interrupted = error { return 0 }
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }

                        guard count > 0 else { return 0 }

                        var writeIdx = 0
                        for raw in state.rawEvents.prefix(count) {
                            guard let id = POSIX.Kernel.Event.ID(pollData: raw.data) else { continue }
                            let (interest, flags) = normalize(raw.events)
                            guard writeIdx < output.count else { break }
                            output[writeIdx] = POSIX.Kernel.Event(
                                id: id,
                                interest: interest,
                                flags: flags
                            )
                            writeIdx += 1
                        }
                        return writeIdx
                    },
                    close: {
                        unsafe (state.eventfd = nil)

                    }
                )

                return POSIX.Kernel.Event.Source(driver: driver, wakeup: wakeup)
            }
        }

    #endif
#endif
