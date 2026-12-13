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

            package let _modify: (POSIX.Kernel.Event.ID, POSIX.Kernel.Event.Interest) throws(Error) -> Void

            package let _deregister: (POSIX.Kernel.Event.ID) throws(Error) -> Void

            package let _arm: (POSIX.Kernel.Event.ID, POSIX.Kernel.Event.Interest) throws(Error) -> Void

            package let _poll: (Clock.Continuous.Deadline?, inout [POSIX.Kernel.Event]) throws(Error) -> Int

            package let _close: () -> Void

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
                close: @escaping () -> Void
            ) {

                final class Shared {

                    // swiftlint:disable:next syntactic_sugar
                    typealias Registry = Dictionary::Dictionary<
                        POSIX.Kernel.Event.ID, Registration
                    >
                    var nextID = POSIX.Kernel.Event.ID(_unchecked: 0)
                    var registry = Registry()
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

                    guard let removed = shared.registry.remove(forKey: id) else { return }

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
                        if shared.registry.contains(key: buffer[read].id) {
                            if write != read { buffer[write] = buffer[read] }
                            write += 1
                        }
                    }

                    for i in 0..<write {
                        let event = buffer[i]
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
                    close()
                }
            }
        }
    }
#endif
