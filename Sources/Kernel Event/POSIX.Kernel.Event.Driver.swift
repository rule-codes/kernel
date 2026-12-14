#if !os(Windows)
    import Dictionary
    import Hash_Table_Indexed
    import Buffer
    import Buffer_Linear
    import Storage
    import Memory

    extension POSIX.Kernel.Event {

        public struct Driver: ~Copyable {

            package let _register:
                (consuming POSIX.Kernel.Descriptor, POSIX.Kernel.Event.Interest, POSIX.Kernel.Event.Trigger)
                    throws(Error) -> POSIX.Kernel.Event.ID

            package let _attach: (borrowing POSIX.Kernel.Descriptor, POSIX.Kernel.Event.Interest) throws(Error) -> POSIX.Kernel.Event.ID

            package let _detach: (POSIX.Kernel.Event.ID, borrowing POSIX.Kernel.Descriptor) throws(Error) -> Void

            package let _modify: (POSIX.Kernel.Event.ID, POSIX.Kernel.Event.Interest) throws(Error) -> Void

            package let _deregister: (POSIX.Kernel.Event.ID) throws(Error) -> Void

            package let _arm: (POSIX.Kernel.Event.ID, POSIX.Kernel.Event.Interest) throws(Error) -> Void

            package let _poll: (Clock.Continuous.Deadline?, inout [POSIX.Kernel.Event]) throws(Error) -> Int

            package let _close: () -> Void

            package let _timer: () throws(Error) -> POSIX.Kernel.Event.ID

            package let _schedule: (POSIX.Kernel.Event.ID, Clock.Continuous.Instant?) throws(Error) -> Void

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

                final class Shared {

                    // swiftlint:disable:next syntactic_sugar
                    typealias Registry = Dictionary::Dictionary<
                        POSIX.Kernel.Event.ID, Registration
                    >
                    var nextID = POSIX.Kernel.Event.ID(_unchecked: 0)
                    var registry = Registry()
                    var timers: Swift.Set<POSIX.Kernel.Event.ID> = []
                }

                let shared = Shared()

                self._register = {
                    (
                        descriptor: consuming POSIX.Kernel.Descriptor,
                        interest: POSIX.Kernel.Event.Interest,
                        trigger: POSIX.Kernel.Event.Trigger
                    ) throws(Error) -> POSIX.Kernel.Event.ID in

                    shared.nextID = shared.nextID.map { $0 &+ 1 }
                    let id = shared.nextID

                    try add(descriptor, id, interest, trigger)

                    var box: POSIX.Kernel.Descriptor? = consume descriptor
                    guard let owned = box.take() else {
                        preconditionFailure("The descriptor box was just filled")
                    }
                    shared.registry.insert(
                        key: id,
                        value: Registration(descriptor: owned, interest: interest, trigger: trigger)
                    )

                    return id
                }

                self._attach = {
                    (
                        descriptor: borrowing POSIX.Kernel.Descriptor,
                        interest: POSIX.Kernel.Event.Interest
                    ) throws(Error) -> POSIX.Kernel.Event.ID in

                    shared.nextID = shared.nextID.map { $0 &+ 1 }
                    let id = shared.nextID

                    try add(descriptor, id, interest, .edge)

                    shared.registry.insert(
                        key: id,
                        value: Registration(descriptor: .invalid, interest: interest, trigger: .edge, isLent: true)
                    )

                    return id
                }

                self._detach = {
                    (id: POSIX.Kernel.Event.ID, descriptor: borrowing POSIX.Kernel.Descriptor) throws(Error) in

                    guard let removed = shared.registry.remove(forKey: id) else { return }

                    try remove(descriptor, id, removed.interest)
                }

                self._modify = {
                    (id: POSIX.Kernel.Event.ID, newInterest: POSIX.Kernel.Event.Interest) throws(Error) in

                    guard var entry = shared.registry.remove(forKey: id) else {
                        throw Error.notRegistered
                    }
                    do throws(Error) {
                        try modify(entry.descriptor, id, entry.interest, newInterest, entry.trigger)
                    } catch {
                        shared.registry.insert(key: id, value: consume entry)
                        throw error
                    }
                    entry.interest = newInterest
                    shared.registry.insert(key: id, value: consume entry)
                }

                self._deregister = {
                    (id: POSIX.Kernel.Event.ID) throws(Error) in

                    if shared.timers.remove(id) != nil {
                        try timer.remove(id)
                        return
                    }
                    guard let removed = shared.registry.remove(forKey: id) else { return }
                    guard !removed.isLent else {
                        shared.registry.insert(key: id, value: consume removed)
                        throw Error.invalidDescriptor
                    }

                    try remove(removed.descriptor, id, removed.interest)
                }

                self._arm = {
                    (id: POSIX.Kernel.Event.ID, interest: POSIX.Kernel.Event.Interest) throws(Error) in

                    guard var entry = shared.registry.remove(forKey: id) else {
                        throw Error.notRegistered
                    }
                    guard entry.trigger == .oneShot else {
                        shared.registry.insert(key: id, value: consume entry)
                        return
                    }

                    entry.armedInterest.formUnion(interest)
                    let combined = entry.armedInterest
                    do throws(Error) {
                        try arm(entry.descriptor, id, combined)
                    } catch {
                        shared.registry.insert(key: id, value: consume entry)
                        throw error
                    }
                    shared.registry.insert(key: id, value: consume entry)
                }

                self._poll = {
                    (
                        deadline: Clock.Continuous.Deadline?,
                        buffer: inout [POSIX.Kernel.Event]
                    ) throws(Error) -> Int in

                    let rawCount = try poll(deadline, &buffer)
                    guard rawCount > 0 else { return 0 }

                    var write = 0
                    for read in (0..<rawCount) {
                        let event = buffer[read]
                        if shared.timers.contains(event.id) {
                            buffer[write] = POSIX.Kernel.Event(id: event.id, interest: .timer, flags: event.flags)
                            write += 1
                        } else if shared.registry.contains(key: event.id) {
                            if write != read { buffer[write] = event }
                            write += 1
                        }
                    }

                    for i in 0..<write {
                        let event = buffer[i]
                        if event.interest == .timer { continue }
                        guard var entry = shared.registry.remove(forKey: event.id) else {
                            continue
                        }
                        guard entry.trigger == .oneShot else {
                            shared.registry.insert(key: event.id, value: consume entry)
                            continue
                        }
                        let residual = entry.armedInterest.subtracting(event.interest)
                        entry.armedInterest = residual
                        if !residual.isEmpty {

                            do throws(Error) {
                                try arm(entry.descriptor, event.id, residual)
                            } catch {
                            }
                        }
                        shared.registry.insert(key: event.id, value: consume entry)
                    }

                    return write
                }

                self._close = {
                    shared.registry.removeAll(capacity: .released)
                    for id in shared.timers {
                        do throws(Error) {
                            try timer.remove(id)
                        } catch {
                        }
                    }
                    shared.timers.removeAll()
                    close()
                }

                self._timer = {
                    () throws(Error) -> POSIX.Kernel.Event.ID in

                    shared.nextID = shared.nextID.map { $0 &+ 1 }
                    let id = shared.nextID
                    try timer.add(id)
                    shared.timers.insert(id)
                    return id
                }

                self._schedule = {
                    (id: POSIX.Kernel.Event.ID, instant: Clock.Continuous.Instant?) throws(Error) in

                    guard shared.timers.contains(id) else { throw Error.notRegistered }
                    if let instant {
                        try timer.arm(id, instant)
                    } else {
                        try timer.disarm(id)
                    }
                }
            }
        }
    }
#endif
