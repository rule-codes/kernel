#if !os(Windows)
    extension POSIX.Kernel.Event {

        public struct Source: ~Copyable {
            package let driver: POSIX.Kernel.Event.Driver

            public let wakeup: POSIX.Kernel.Wakeup.Channel

            public init(driver: consuming POSIX.Kernel.Event.Driver, wakeup: POSIX.Kernel.Wakeup.Channel) {
                self.driver = driver
                self.wakeup = wakeup
            }
        }
    }

    extension POSIX.Kernel.Event.Source {
        public func register(
            descriptor: consuming POSIX.Kernel.Descriptor,
            interest: POSIX.Kernel.Event.Interest
        ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.ID {
            try driver._register(descriptor, interest)
        }

        public func modify(
            id: POSIX.Kernel.Event.ID,
            interest: POSIX.Kernel.Event.Interest
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._modify(id, interest)
        }

        public func deregister(
            id: POSIX.Kernel.Event.ID
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._deregister(id)
        }

        public func arm(
            id: POSIX.Kernel.Event.ID,
            interest: POSIX.Kernel.Event.Interest
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._arm(id, interest)
        }

        public func poll(
            deadline: Clock.Continuous.Deadline?,
            into buffer: inout [POSIX.Kernel.Event]
        ) throws(POSIX.Kernel.Event.Driver.Error) -> Int {
            try driver._poll(deadline, &buffer)
        }

        public consuming func close() {
            driver._close()
        }
    }
#endif

#if !os(Windows)
    extension POSIX.Kernel.Event.Source {

        public static func platform() throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
            #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
                try .kqueue()
            #elseif os(Linux)
                try .epoll()
            #else

                throw .unsupportedPlatform
            #endif
        }
    }
#endif

#if !os(Windows)
    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        import Cardinal
        import Darwin_Kernel
        public import POSIX_Kernel_Descriptor

        extension POSIX.Kernel.Event.Source {

            static func kevents(
                fd: borrowing POSIX.Kernel.Descriptor,
                id: POSIX.Kernel.Event.ID,
                interest: POSIX.Kernel.Event.Interest,
                flags: Darwin.Kernel.Event.Queue.Flags
            ) -> [Darwin.Kernel.Event.Queue.Event] {
                var events: [Darwin.Kernel.Event.Queue.Event] = []

                if interest.contains(.read) {
                    events.append(
                        Darwin.Kernel.Event.Queue.Event(
                            id: POSIX.Kernel.Event.ID.descriptor(fd).retag(),
                            filter: .read,
                            flags: flags,
                            data: id.map { UInt64($0) }.retag(Darwin.Kernel.Event.Queue.Event.self)
                        )
                    )
                }
                if interest.contains(.write) {
                    events.append(
                        Darwin.Kernel.Event.Queue.Event(
                            id: POSIX.Kernel.Event.ID.descriptor(fd).retag(),
                            filter: .write,
                            flags: flags,
                            data: id.map { UInt64($0) }.retag(Darwin.Kernel.Event.Queue.Event.self)
                        )
                    )
                }

                if let notes = Darwin.Kernel.Event.Queue.Filter.Flags(interest.intersection(.vnode)) {
                    events.append(
                        Darwin.Kernel.Event.Queue.Event(
                            id: POSIX.Kernel.Event.ID.descriptor(fd).retag(),
                            filter: .vnode,
                            flags: flags,
                            fflags: notes,
                            data: id.map { UInt64($0) }.retag(Darwin.Kernel.Event.Queue.Event.self)
                        )
                    )
                }

                return events
            }
        }

        extension POSIX.Kernel.Event.Source {

            @available(*, deprecated, message: "rewrite: kqueue(maximum: Kernel.Event.Count(UInt(clamping: $0)))")
            @_disfavoredOverload
            public static func kqueue(
                maxEvents: Int
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
                try kqueue(maximum: POSIX.Kernel.Event.Count(UInt(clamping: maxEvents)))
            }

            @available(*, deprecated, renamed: "kqueue(maximum:)")
            public static func kqueue(
                maxEvents count: POSIX.Kernel.Event.Count
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
                try kqueue(maximum: count)
            }

            public static func kqueue(
                maximum count: POSIX.Kernel.Event.Count = 256
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Source {
                let maxEvents = Int(clamping: count)

                final class State {
                    let kq: Darwin.Kernel.Event.Queue
                    var rawEvents: [Darwin.Kernel.Event.Queue.Event]

                    init(kq: consuming Darwin.Kernel.Event.Queue, maxEvents: Int) {
                        self.kq = kq
                        self.rawEvents = [Darwin.Kernel.Event.Queue.Event](
                            repeating: Darwin.Kernel.Event.Queue.Event(id: .init(_unchecked: 0), filter: .read, flags: .none),
                            count: maxEvents
                        )
                    }
                }

                var kq: Darwin.Kernel.Event.Queue
                do throws(Darwin.Kernel.Event.Queue.Error) {
                    kq = try Darwin.Kernel.Event.Queue()
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                let wakeup: POSIX.Kernel.Wakeup.Channel
                do throws(Darwin.Kernel.Event.Queue.Error) {
                    let signal = try kq.wakeup()
                    wakeup = POSIX.Kernel.Wakeup.Channel(signal: signal)
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                let state = State(kq: consume kq, maxEvents: maxEvents)

                let addFlags: Darwin.Kernel.Event.Queue.Flags = .add | .clear | .dispatch

                let driver = POSIX.Kernel.Event.Driver(
                    add: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            id: POSIX.Kernel.Event.ID,
                            interest: POSIX.Kernel.Event.Interest
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let events = kevents(fd: fd, id: id, interest: interest, flags: addFlags)
                        guard !events.isEmpty else { return }
                        do throws(Darwin.Kernel.Event.Queue.Error) {
                            try state.kq.register(events: events)
                        } catch {
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }
                    },
                    modify: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            id: POSIX.Kernel.Event.ID,
                            old: POSIX.Kernel.Event.Interest,
                            new: POSIX.Kernel.Event.Interest
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        var toRemove = old.subtracting(new).subtracting(.vnode)
                        var toAdd = new.subtracting(old).subtracting(.vnode)
                        if old.intersection(.vnode) != new.intersection(.vnode) {
                            if new.isDisjoint(with: .vnode) {
                                toRemove.formUnion(old.intersection(.vnode))
                            } else {
                                toAdd.formUnion(new.intersection(.vnode))
                            }
                        }
                        var events = kevents(fd: fd, id: id, interest: toRemove, flags: .delete)
                        events.append(
                            contentsOf: kevents(fd: fd, id: id, interest: toAdd, flags: addFlags)
                        )
                        guard !events.isEmpty else { return }
                        do throws(Darwin.Kernel.Event.Queue.Error) {
                            try state.kq.register(events: events)
                        } catch {
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }
                    },
                    remove: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            id: POSIX.Kernel.Event.ID,
                            interest: POSIX.Kernel.Event.Interest
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let events = kevents(fd: fd, id: id, interest: interest, flags: .delete)
                        guard !events.isEmpty else { return }
                        do throws(Darwin.Kernel.Event.Queue.Error) {
                            try state.kq.register(events: events)
                        } catch {
                            if case .kevent(let code) = error,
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

                        let armFlags: Darwin.Kernel.Event.Queue.Flags = .add | .enable | .clear | .dispatch
                        let events = kevents(fd: fd, id: id, interest: interest, flags: armFlags)
                        guard !events.isEmpty else { return }
                        do throws(Darwin.Kernel.Event.Queue.Error) {
                            try state.kq.register(events: events)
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
                        do throws(Darwin.Kernel.Event.Queue.Error) {
                            if requestCount == state.rawEvents.count {
                                count = try state.kq.poll(into: &state.rawEvents, timeout: timeout)
                            } else {
                                var scratch = Array(state.rawEvents[0..<requestCount])
                                count = try state.kq.poll(into: &scratch, timeout: timeout)
                                state.rawEvents.replaceSubrange(0..<requestCount, with: scratch)
                            }
                        } catch {
                            if case .interrupted = error { return 0 }
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }

                        guard count > 0 else { return 0 }

                        var writeIdx = 0
                        for raw in state.rawEvents.prefix(count) {
                            if raw.filter == .user { continue }

                            let id = raw.data.map { UInt(truncatingIfNeeded: $0) }.retag(
                                POSIX.Kernel.Event.self
                            )

                            var interest: POSIX.Kernel.Event.Interest = []
                            if raw.filter == .read { interest.insert(.read) }
                            if raw.filter == .write { interest.insert(.write) }
                            if raw.filter == .vnode { interest.formUnion(POSIX.Kernel.Event.Interest(raw.fflags)) }

                            var flags: POSIX.Kernel.Event.Options = []
                            if raw.flags.contains(.eof) {
                                flags.insert(.hangup)
                                if raw.filter == .read {
                                    flags.insert(.hangup(.read))
                                } else if raw.filter == .write {
                                    flags.insert(.hangup(.write))
                                }
                            }
                            if raw.flags.contains(.error) { flags.insert(.error) }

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

                    }
                )

                return POSIX.Kernel.Event.Source(driver: driver, wakeup: wakeup)
            }
        }

    #endif
#endif

#if !os(Windows)
    #if os(Linux)

        import Cardinal
        import Linux_Kernel

        private typealias RawEvent = Linux.Kernel.Event.Poll.Event

        extension POSIX.Kernel.Event.Source {

            static func events(
                oneShot interest: POSIX.Kernel.Event.Interest
            ) -> Linux.Kernel.Event.Poll.Events {
                var events = Linux.Kernel.Event.Poll.Events(
                    interest: Linux.Kernel.Event.Interest(interest)
                )
                events.insert(.et)
                events.insert(.oneshot)
                return events
            }

            static func normalize(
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
                        unsafe self.eventfd = consume eventfd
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
                        unsafe state.eventfd = nil

                    }
                )

                return POSIX.Kernel.Event.Source(driver: driver, wakeup: wakeup)
            }
        }

    #endif
#endif
