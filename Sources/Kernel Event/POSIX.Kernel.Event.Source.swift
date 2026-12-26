#if !os(Windows)
    extension POSIX.Kernel.Event {

        public struct Source: ~Copyable {
            package let driver: POSIX.Kernel.Event.Driver

            public let wakeup: POSIX.Kernel.Wakeup.Channel

            @_spi(Syscall)
            public let rawDescriptor: Swift.Int32

            public init(
                driver: consuming POSIX.Kernel.Event.Driver,
                wakeup: POSIX.Kernel.Wakeup.Channel,
                rawDescriptor: Swift.Int32 = -1
            ) {
                self.driver = driver
                self.wakeup = wakeup
                self.rawDescriptor = rawDescriptor
            }
        }
    }

    extension POSIX.Kernel.Event.Source {
        public func register(
            descriptor: consuming POSIX.Kernel.Descriptor,
            interest: POSIX.Kernel.Event.Interest,
            trigger: POSIX.Kernel.Event.Trigger = .oneShot
        ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.ID {
            try driver._register(descriptor, interest, trigger)
        }

        public func register(
            lent descriptor: borrowing POSIX.Kernel.Descriptor,
            interest: POSIX.Kernel.Event.Interest,
            trigger: POSIX.Kernel.Event.Trigger = .edge
        ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.ID {
            guard trigger != .oneShot else { throw .invalidDescriptor }
            return try driver._attach(descriptor, interest, trigger)
        }

        public func modify(
            id: POSIX.Kernel.Event.ID,
            interest: POSIX.Kernel.Event.Interest,
            lent descriptor: borrowing POSIX.Kernel.Descriptor
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._modify(id, interest, lent: descriptor)
        }

        public func deregister(
            id: POSIX.Kernel.Event.ID,
            lent descriptor: borrowing POSIX.Kernel.Descriptor
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._detach(id, descriptor)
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
        ) throws(POSIX.Kernel.Event.Driver.Error) -> Cardinal {
            Cardinal(UInt(try driver._poll(deadline, &buffer)))
        }

        public consuming func close() {
            driver._close()
        }
    }

    extension POSIX.Kernel.Event.Source {

        public func timer() throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.ID {
            try driver._timer()
        }

        public func arm(
            id: POSIX.Kernel.Event.ID,
            at instant: Clock.Continuous.Instant
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._schedule(id, instant)
        }

        public func disarm(
            id: POSIX.Kernel.Event.ID
        ) throws(POSIX.Kernel.Event.Driver.Error) {
            try driver._schedule(id, nil)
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
        @_spi(Syscall) public import POSIX_Kernel_Descriptor

        extension POSIX.Kernel.Event.Source {

            static func kevents(
                fd: borrowing POSIX.Kernel.Descriptor,
                id: POSIX.Kernel.Event.ID,
                interest: POSIX.Kernel.Event.Interest,
                flags: Darwin.Kernel.Event.Queue.Flags
            ) -> [Darwin.Kernel.Event.Queue.Event] {
                var events: [Darwin.Kernel.Event.Queue.Event] = []

                if interest.contains(.read) || interest.contains(.readable) {
                    events.append(
                        Darwin.Kernel.Event.Queue.Event(
                            id: POSIX.Kernel.Event.ID.descriptor(fd._rawValue).retag(),
                            filter: .read,
                            flags: flags,
                            data: id.map { UInt64($0) }.retag(Darwin.Kernel.Event.Queue.Event.self)
                        )
                    )
                }
                if interest.contains(.write) {
                    events.append(
                        Darwin.Kernel.Event.Queue.Event(
                            id: POSIX.Kernel.Event.ID.descriptor(fd._rawValue).retag(),
                            filter: .write,
                            flags: flags,
                            data: id.map { UInt64($0) }.retag(Darwin.Kernel.Event.Queue.Event.self)
                        )
                    )
                }

                if let notes = Darwin.Kernel.Event.Queue.Filter.Flags(interest.intersection(.vnode)) {
                    events.append(
                        Darwin.Kernel.Event.Queue.Event(
                            id: POSIX.Kernel.Event.ID.descriptor(fd._rawValue).retag(),
                            filter: .vnode,
                            flags: flags.contains(.add) ? flags | .clear : flags,
                            fflags: notes,
                            data: id.map { UInt64($0) }.retag(Darwin.Kernel.Event.Queue.Event.self)
                        )
                    )
                }

                return events
            }

            static func filtered(_ interest: POSIX.Kernel.Event.Interest) -> POSIX.Kernel.Event.Interest {
                var filtered = interest.subtracting([.readable, .hangup])
                if interest.contains(.readable) { filtered.insert(.read) }
                return filtered
            }
        }

        extension POSIX.Kernel.Event.Source {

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

                func addFlags(_ trigger: POSIX.Kernel.Event.Trigger) -> Darwin.Kernel.Event.Queue.Flags {
                    switch trigger {
                    case .oneShot: .add | .clear | .dispatch
                    case .edge: .add | .clear
                    case .level: .add
                    }
                }

                let driver = POSIX.Kernel.Event.Driver(
                    add: {
                        (
                            fd: borrowing POSIX.Kernel.Descriptor,
                            id: POSIX.Kernel.Event.ID,
                            interest: POSIX.Kernel.Event.Interest,
                            trigger: POSIX.Kernel.Event.Trigger
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let events = kevents(fd: fd, id: id, interest: interest, flags: addFlags(trigger))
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
                            new: POSIX.Kernel.Event.Interest,
                            trigger: POSIX.Kernel.Event.Trigger
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let oldFilters = filtered(old)
                        let newFilters = filtered(new)
                        var toRemove = oldFilters.subtracting(newFilters).subtracting(.vnode)
                        var toAdd = newFilters.subtracting(oldFilters).subtracting(.vnode)
                        if old.intersection(.vnode) != new.intersection(.vnode) {
                            if new.isDisjoint(with: .vnode) {
                                toRemove.formUnion(old.intersection(.vnode))
                            } else {
                                toAdd.formUnion(new.intersection(.vnode))
                            }
                        }
                        var events = kevents(fd: fd, id: id, interest: toRemove, flags: .delete)
                        events.append(
                            contentsOf: kevents(fd: fd, id: id, interest: toAdd, flags: addFlags(trigger))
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
                                count = Int(bitPattern: try state.kq.poll(into: &state.rawEvents, timeout: timeout))
                            } else {
                                var scratch = Array(state.rawEvents[0..<requestCount])
                                count = Int(bitPattern: try state.kq.poll(into: &scratch, timeout: timeout))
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
                            if raw.filter == .timer { interest.insert(.timer) }
                            if raw.filter == .vnode { interest.formUnion(POSIX.Kernel.Event.Interest(raw.fflags)) }

                            var flags: POSIX.Kernel.Event.Options = []
                            if raw.flags.contains(.eof) {
                                flags.insert(.hangup)
                                if raw.filter == .read {
                                    flags.insert(.hangup(.read))
                                } else if raw.filter == .write {
                                    flags.insert(.hangup(.write))
                                }
                                if raw.filter == .read || raw.filter == .write, raw.fflags != .none {
                                    flags.insert(.error)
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

                    },
                    timer: POSIX.Kernel.Event.Driver.Timer(
                        add: { _ throws(POSIX.Kernel.Event.Driver.Error) in },
                        arm: { id, instant throws(POSIX.Kernel.Event.Driver.Error) in try arm(state.kq, id, at: instant) },
                        disarm: { id throws(POSIX.Kernel.Event.Driver.Error) in try delete(state.kq, id) },
                        remove: { id throws(POSIX.Kernel.Event.Driver.Error) in try delete(state.kq, id) }
                    )
                )

                return POSIX.Kernel.Event.Source(driver: driver, wakeup: wakeup, rawDescriptor: state.kq.rawDescriptor)
            }

            static func timer(
                _ id: POSIX.Kernel.Event.ID,
                flags: Darwin.Kernel.Event.Queue.Flags,
                nanoseconds: Int = 0
            ) -> Darwin.Kernel.Event.Queue.Event {
                Darwin.Kernel.Event.Queue.Event(
                    id: id.retag(),
                    filter: .timer,
                    flags: flags,
                    fflags: .nanoseconds | .continuous | .critical,
                    filterData: Darwin.Kernel.Event.Queue.Filter.Data(nanoseconds),
                    data: id.map { UInt64($0) }.retag(Darwin.Kernel.Event.Queue.Event.self)
                )
            }

            static func arm(
                _ kq: borrowing Darwin.Kernel.Event.Queue,
                _ id: POSIX.Kernel.Event.ID,
                at instant: Clock.Continuous.Instant
            ) throws(POSIX.Kernel.Event.Driver.Error) {
                let remaining = Clock.Continuous.Deadline.at(instant).remaining(at: Clock.Continuous.now) ?? .zero
                let (seconds, attoseconds) = remaining.components
                let nanoseconds = max(1, Int(seconds) * 1_000_000_000 + Int(attoseconds / 1_000_000_000))
                do throws(Darwin.Kernel.Event.Queue.Error) {
                    try kq.register(events: [timer(id, flags: .add | .oneshot, nanoseconds: nanoseconds)])
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }
            }

            static func delete(
                _ kq: borrowing Darwin.Kernel.Event.Queue,
                _ id: POSIX.Kernel.Event.ID
            ) throws(POSIX.Kernel.Event.Driver.Error) {
                do throws(Darwin.Kernel.Event.Queue.Error) {
                    try kq.register(events: [timer(id, flags: .delete)])
                } catch {
                    if case .kevent(let code) = error, code == .ENOENT { return }
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }
            }
        }

    #endif
#endif

#if !os(Windows)
    #if os(Linux)

        import Cardinal
        @_spi(Syscall) import Linux_Kernel
        @_spi(Syscall) import POSIX_Kernel_Descriptor
        import Dictionary

        private typealias RawEvent = Linux.Kernel.Event.Poll.Event

        extension POSIX.Kernel.Event.Source {

            static func events(
                _ interest: POSIX.Kernel.Event.Interest,
                trigger: POSIX.Kernel.Event.Trigger
            ) -> Linux.Kernel.Event.Poll.Events {
                var events = Linux.Kernel.Event.Poll.Events(
                    interest: Linux.Kernel.Event.Interest(interest)
                )
                if interest.contains(.readable) { events.insert(.in) }
                if interest.contains(.hangup) { events.insert(.rdhup) }
                switch trigger {
                case .oneShot:
                    events.insert(.et)
                    events.insert(.oneshot)

                case .edge:
                    events.insert(.et)

                case .level:
                    break
                }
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

                    var timers = Dictionary::Dictionary<POSIX.Kernel.Event.ID, Linux.Kernel.Timer.Descriptor>()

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

                    func timer(
                        _ id: POSIX.Kernel.Event.ID,
                        _ body: (borrowing Linux.Kernel.Timer.Descriptor) throws(Linux.Kernel.Timer.Descriptor.Error) -> Void
                    ) throws(POSIX.Kernel.Event.Driver.Error) {
                        guard let timer = timers.remove(forKey: id) else { throw .notRegistered }
                        do throws(Linux.Kernel.Timer.Descriptor.Error) {
                            try body(timer)
                        } catch {
                            timers.insert(key: id, value: timer)
                            throw POSIX.Kernel.Event.Driver.Error(error)
                        }
                        timers.insert(key: id, value: timer)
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
                            interest: POSIX.Kernel.Event.Interest,
                            trigger: POSIX.Kernel.Event.Trigger
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let event = Linux.Kernel.Event.Poll.Event(
                            events: events(interest, trigger: trigger),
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
                            new: POSIX.Kernel.Event.Interest,
                            trigger: POSIX.Kernel.Event.Trigger
                        ) throws(POSIX.Kernel.Event.Driver.Error) in

                        let event = Linux.Kernel.Event.Poll.Event(
                            events: events(new, trigger: trigger),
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
                            events: events(interest, trigger: .oneShot),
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

                    },
                    timer: POSIX.Kernel.Event.Driver.Timer(
                        add: { id throws(POSIX.Kernel.Event.Driver.Error) in
                            let timer: Linux.Kernel.Timer.Descriptor
                            do throws(Linux.Kernel.Timer.Descriptor.Error) {
                                timer = try Linux.Kernel.Timer.Descriptor.create(clock: .boottime)
                            } catch {
                                throw POSIX.Kernel.Event.Driver.Error(error)
                            }
                            let event = Linux.Kernel.Event.Poll.Event(
                                events: [.in, .et],
                                data: .init(registrationID: id)
                            )
                            do throws(Linux.Kernel.Event.Poll.Error) {
                                try state.epoll.add(fd: timer.descriptor, event: event)
                            } catch {
                                throw POSIX.Kernel.Event.Driver.Error(error)
                            }
                            state.timers.insert(key: id, value: timer)
                        },
                        arm: { id, instant throws(POSIX.Kernel.Event.Driver.Error) in
                            try state.timer(id) { timer throws(Linux.Kernel.Timer.Descriptor.Error) in
                                try timer.arm(at: Linux.Kernel.Time.Specification(instant))
                            }
                        },
                        disarm: { id throws(POSIX.Kernel.Event.Driver.Error) in
                            try state.timer(id) { timer throws(Linux.Kernel.Timer.Descriptor.Error) in
                                try timer.disarm()
                            }
                        },
                        remove: { id throws(POSIX.Kernel.Event.Driver.Error) in
                            guard let timer = state.timers.remove(forKey: id) else { return }
                            do throws(Linux.Kernel.Event.Poll.Error) {
                                try state.epoll.remove(fd: timer.descriptor)
                            } catch {
                                throw POSIX.Kernel.Event.Driver.Error(error)
                            }
                        }
                    )
                )

                return POSIX.Kernel.Event.Source(
                    driver: driver,
                    wakeup: wakeup,
                    rawDescriptor: state.epoll.descriptor._rawValue
                )
            }
        }

    #endif
#endif
