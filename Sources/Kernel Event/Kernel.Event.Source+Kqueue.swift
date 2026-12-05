#if !os(Windows)
    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        import Cardinal
        import Darwin_Kernel

        public import POSIX_Kernel_Descriptor

        extension POSIX.Kernel.Event.Driver.Error {
            init(_ kqueueError: Darwin.Kernel.Event.Queue.Error) {
                switch kqueueError {
                case .create(let code): self = .platform(code)
                case .kevent(let code): self = .platform(code)
                case .interrupted: self = .platform(.EINTR)
                }
            }
        }

        extension POSIX.Kernel.Event.Source {

            fileprivate static func kevents(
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

        extension Darwin.Kernel.Event.Queue.Filter.Flags {

            /// The vnode notes for an interest, or nil when it names none.
            fileprivate init?(_ interest: POSIX.Kernel.Event.Interest) {
                var notes: Self = .none
                if interest.contains(.change) { notes = notes | .write | .extend }
                if interest.contains(.attributes) { notes = notes | .attrib | .link }
                if interest.contains(.rename) { notes = notes | .rename }
                if interest.contains(.delete) { notes = notes | .delete }
                if interest.contains(.revoke) { notes = notes | .revoke }
                guard notes != .none else { return nil }
                self = notes
            }
        }

        extension POSIX.Kernel.Event.Interest {

            /// The vnode interests a fired event's notes report.
            fileprivate init(_ notes: Darwin.Kernel.Event.Queue.Filter.Flags) {
                self = []
                if notes.contains(.write) || notes.contains(.extend) { insert(.change) }
                if notes.contains(.attrib) || notes.contains(.link) { insert(.attributes) }
                if notes.contains(.rename) { insert(.rename) }
                if notes.contains(.delete) { insert(.delete) }
                if notes.contains(.revoke) { insert(.revoke) }
            }
        }

        extension POSIX.Kernel.Event.Source {

            @available(*, deprecated, message: "rewrite: kqueue(maximum: Kernel.Event.Count(UInt(clamping: $0)))")
            @_disfavoredOverload
            public static func kqueue(
                maxEvents: Int
            ) throws(Kernel.Event.Driver.Error) -> Kernel.Event.Source {
                try kqueue(maximum: Kernel.Event.Count(UInt(clamping: maxEvents)))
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
                        ) throws(Kernel.Event.Driver.Error) in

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
                        ) throws(Kernel.Event.Driver.Error) in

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
                        ) throws(Kernel.Event.Driver.Error) in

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
                        ) throws(Kernel.Event.Driver.Error) in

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
                        ) throws(Kernel.Event.Driver.Error) -> Int in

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
