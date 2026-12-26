#if !os(Windows)
    import Dictionary
    import Hash_Table_Indexed
    import Buffer
    import Buffer_Linear
    import Storage
    import Memory

    extension POSIX.Kernel.Event {

        public struct Driver: ~Copyable {

            private let state: State

            public init(
                add:
                    @escaping (
                        _ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID,
                        _ interest: POSIX.Kernel.Event.Interest, _ trigger: POSIX.Kernel.Event.Trigger
                    ) throws(Error) -> Void,
                modify:
                    @escaping (
                        _ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID,
                        _ old: POSIX.Kernel.Event.Interest, _ new: POSIX.Kernel.Event.Interest,
                        _ trigger: POSIX.Kernel.Event.Trigger
                    ) throws(Error) -> Void,
                remove:
                    @escaping (
                        _ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID,
                        _ interest: POSIX.Kernel.Event.Interest
                    ) throws(Error) -> Void,
                arm:
                    @escaping (
                        _ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID,
                        _ interest: POSIX.Kernel.Event.Interest
                    ) throws(Error) -> Void,
                poll:
                    @escaping (
                        _ deadline: Clock.Continuous.Deadline?, _ output: inout [POSIX.Kernel.Event]
                    ) throws(Error) -> Int,
                close: @escaping () -> Void,
                timer: Timer = .unsupported
            ) {
                self.state = State(add: add, modify: modify, remove: remove, arm: arm, poll: poll, close: close, timer: timer)
            }
        }
    }

    extension POSIX.Kernel.Event.Driver {

        private final class State {
            let add: (_ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ interest: POSIX.Kernel.Event.Interest, _ trigger: POSIX.Kernel.Event.Trigger) throws(Error) -> Void
            let modify:
                (_ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ old: POSIX.Kernel.Event.Interest, _ new: POSIX.Kernel.Event.Interest, _ trigger: POSIX.Kernel.Event.Trigger)
                    throws(Error) -> Void
            let remove: (_ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ interest: POSIX.Kernel.Event.Interest) throws(Error) -> Void
            let arm: (_ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ interest: POSIX.Kernel.Event.Interest) throws(Error) -> Void
            let poll: (_ deadline: Clock.Continuous.Deadline?, _ output: inout [POSIX.Kernel.Event]) throws(Error) -> Int
            let close: () -> Void
            let timer: Timer
            var nextID = POSIX.Kernel.Event.ID(_unchecked: 0)
            var registry = Dictionary::Dictionary<POSIX.Kernel.Event.ID, Registration>()
            var timers: Swift.Set<POSIX.Kernel.Event.ID> = []

            init(
                add:
                    @escaping (_ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ interest: POSIX.Kernel.Event.Interest, _ trigger: POSIX.Kernel.Event.Trigger) throws(Error) ->
                    Void,
                modify:
                    @escaping (
                        _ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ old: POSIX.Kernel.Event.Interest, _ new: POSIX.Kernel.Event.Interest,
                        _ trigger: POSIX.Kernel.Event.Trigger
                    ) throws(Error) -> Void,
                remove: @escaping (_ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ interest: POSIX.Kernel.Event.Interest) throws(Error) -> Void,
                arm: @escaping (_ fd: borrowing POSIX.Kernel.Descriptor, _ id: POSIX.Kernel.Event.ID, _ interest: POSIX.Kernel.Event.Interest) throws(Error) -> Void,
                poll: @escaping (_ deadline: Clock.Continuous.Deadline?, _ output: inout [POSIX.Kernel.Event]) throws(Error) -> Int,
                close: @escaping () -> Void,
                timer: Timer
            ) {
                self.add = add
                self.modify = modify
                self.remove = remove
                self.arm = arm
                self.poll = poll
                self.close = close
                self.timer = timer
            }
        }
    }

    extension POSIX.Kernel.Event.Driver {

        package func _register(
            _ descriptor: consuming POSIX.Kernel.Descriptor,
            _ interest: POSIX.Kernel.Event.Interest,
            _ trigger: POSIX.Kernel.Event.Trigger
        ) throws(Error) -> POSIX.Kernel.Event.ID {
            state.nextID = state.nextID.map { $0 &+ 1 }
            let id = state.nextID

            try state.add(descriptor, id, interest, trigger)

            var box: POSIX.Kernel.Descriptor? = consume descriptor
            guard let owned = box.take() else {
                preconditionFailure("The descriptor box was just filled")
            }
            state.registry.insert(
                key: id,
                value: Registration(descriptor: owned, interest: interest, trigger: trigger)
            )

            return id
        }

        package func _attach(
            _ descriptor: borrowing POSIX.Kernel.Descriptor,
            _ interest: POSIX.Kernel.Event.Interest,
            _ trigger: POSIX.Kernel.Event.Trigger = .edge
        ) throws(Error) -> POSIX.Kernel.Event.ID {
            state.nextID = state.nextID.map { $0 &+ 1 }
            let id = state.nextID

            try state.add(descriptor, id, interest, trigger)

            state.registry.insert(
                key: id,
                value: Registration(descriptor: .invalid, interest: interest, trigger: trigger, isLent: true)
            )

            return id
        }

        package func _detach(_ id: POSIX.Kernel.Event.ID, _ descriptor: borrowing POSIX.Kernel.Descriptor) throws(Error) {
            guard let removed = state.registry.remove(forKey: id) else { return }

            try state.remove(descriptor, id, removed.interest)
        }

        package func _modify(_ id: POSIX.Kernel.Event.ID, _ newInterest: POSIX.Kernel.Event.Interest) throws(Error) {
            guard var entry = state.registry.remove(forKey: id) else {
                throw Error.notRegistered
            }
            guard !entry.isLent else {
                state.registry.insert(key: id, value: consume entry)
                throw Error.invalidDescriptor
            }
            do throws(Error) {
                try state.modify(entry.descriptor, id, entry.interest, newInterest, entry.trigger)
            } catch {
                state.registry.insert(key: id, value: consume entry)
                throw error
            }
            entry.interest = newInterest
            state.registry.insert(key: id, value: consume entry)
        }

        package func _modify(
            _ id: POSIX.Kernel.Event.ID,
            _ newInterest: POSIX.Kernel.Event.Interest,
            lent descriptor: borrowing POSIX.Kernel.Descriptor
        ) throws(Error) {
            guard var entry = state.registry.remove(forKey: id) else {
                throw Error.notRegistered
            }
            guard entry.isLent else {
                state.registry.insert(key: id, value: consume entry)
                throw Error.invalidDescriptor
            }
            do throws(Error) {
                try state.modify(descriptor, id, entry.interest, newInterest, entry.trigger)
            } catch {
                state.registry.insert(key: id, value: consume entry)
                throw error
            }
            entry.interest = newInterest
            state.registry.insert(key: id, value: consume entry)
        }

        package func _deregister(_ id: POSIX.Kernel.Event.ID) throws(Error) {
            if state.timers.remove(id) != nil {
                try state.timer.remove(id)
                return
            }
            guard let removed = state.registry.remove(forKey: id) else { return }
            guard !removed.isLent else {
                state.registry.insert(key: id, value: consume removed)
                throw Error.invalidDescriptor
            }

            try state.remove(removed.descriptor, id, removed.interest)
        }

        package func _arm(_ id: POSIX.Kernel.Event.ID, _ interest: POSIX.Kernel.Event.Interest) throws(Error) {
            guard var entry = state.registry.remove(forKey: id) else {
                throw Error.notRegistered
            }
            guard entry.trigger == .oneShot else {
                state.registry.insert(key: id, value: consume entry)
                return
            }

            entry.armedInterest.formUnion(interest)
            let combined = entry.armedInterest
            do throws(Error) {
                try state.arm(entry.descriptor, id, combined)
            } catch {
                state.registry.insert(key: id, value: consume entry)
                throw error
            }
            state.registry.insert(key: id, value: consume entry)
        }

        package func _poll(
            _ deadline: Clock.Continuous.Deadline?,
            _ buffer: inout [POSIX.Kernel.Event]
        ) throws(Error) -> Int {
            let rawCount = try state.poll(deadline, &buffer)
            guard rawCount > 0 else { return 0 }

            var write = 0
            for read in (0..<rawCount) {
                let event = buffer[read]
                if state.timers.contains(event.id) {
                    buffer[write] = POSIX.Kernel.Event(id: event.id, interest: .timer, flags: event.flags)
                    write += 1
                } else if state.registry.contains(key: event.id) {
                    if write != read { buffer[write] = event }
                    write += 1
                }
            }

            for i in 0..<write {
                let event = buffer[i]
                if event.interest == .timer { continue }
                _ = state.registry.modify(forKey: event.id) { (entry: inout Registration) in
                    guard entry.trigger == .oneShot else { return }
                    var reported = event.interest
                    if reported.contains(.read) { reported.insert(.readable) }
                    if event.flags.contains(.hangup(.read)) { reported.insert(.hangup) }
                    let residual = entry.armedInterest.subtracting(reported)
                    entry.armedInterest = residual
                    guard !residual.isEmpty else { return }
                    do throws(Error) {
                        try state.arm(entry.descriptor, event.id, residual)
                    } catch {
                    }
                }
            }

            return write
        }

        package func _close() {
            state.registry.removeAll(capacity: .released)
            for id in state.timers {
                do throws(Error) {
                    try state.timer.remove(id)
                } catch {
                }
            }
            state.timers.removeAll()
            state.close()
        }

        package func _timer() throws(Error) -> POSIX.Kernel.Event.ID {
            state.nextID = state.nextID.map { $0 &+ 1 }
            let id = state.nextID
            try state.timer.add(id)
            state.timers.insert(id)
            return id
        }

        package func _schedule(_ id: POSIX.Kernel.Event.ID, _ instant: Clock.Continuous.Instant?) throws(Error) {
            guard state.timers.contains(id) else { throw Error.notRegistered }
            if let instant {
                try state.timer.arm(id, instant)
            } else {
                try state.timer.disarm(id)
            }
        }
    }
#endif
