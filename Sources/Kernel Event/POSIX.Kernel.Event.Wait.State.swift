#if !os(Windows)
    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        import Cardinal
        import Darwin_Kernel

        extension POSIX.Kernel.Event.Wait {

            package final class State {

                let queue: Darwin.Kernel.Event.Queue

                init(queue: consuming Darwin.Kernel.Event.Queue) {
                    self.queue = queue
                }
            }
        }

        extension POSIX.Kernel.Event.Wait.State {

            static let token = POSIX.Kernel.Event.ID(_unchecked: 1)

            static func make() throws(POSIX.Kernel.Event.Driver.Error) -> (
                POSIX.Kernel.Event.Wait.State, POSIX.Kernel.Wakeup.Channel
            ) {
                do throws(Darwin.Kernel.Event.Queue.Error) {
                    let queue = try Darwin.Kernel.Event.Queue()
                    let signal = try queue.wakeup()
                    return (POSIX.Kernel.Event.Wait.State(queue: queue), POSIX.Kernel.Wakeup.Channel(signal: signal))
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }
            }

            func wait(
                for interest: POSIX.Kernel.Event.Interest,
                on descriptor: borrowing POSIX.Kernel.Descriptor,
                until deadline: Clock.Continuous.Deadline?
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Wait.Outcome {
                let changes = POSIX.Kernel.Event.Source.kevents(
                    fd: descriptor,
                    id: Self.token,
                    interest: interest,
                    flags: .add | .oneshot
                )
                do throws(Darwin.Kernel.Event.Queue.Error) {
                    try queue.register(events: changes)
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }
                let removals = POSIX.Kernel.Event.Source.kevents(
                    fd: descriptor,
                    id: Self.token,
                    interest: interest,
                    flags: .delete
                )
                defer {
                    for removal in removals {
                        try? queue.register(events: [removal])
                    }
                }

                var events = [Darwin.Kernel.Event.Queue.Event](
                    repeating: Darwin.Kernel.Event.Queue.Event(id: .init(_unchecked: 0), filter: .read, flags: .none),
                    count: changes.count + 1
                )
                while true {
                    let timeout = deadline.flatMap { $0.remaining(at: Clock.Continuous.now) }
                    let count: Int
                    do throws(Darwin.Kernel.Event.Queue.Error) {
                        count = Int(bitPattern: try queue.poll(into: &events, timeout: timeout))
                    } catch {
                        if case .interrupted = error { continue }
                        throw POSIX.Kernel.Event.Driver.Error(error)
                    }

                    var woken = false
                    var ready: POSIX.Kernel.Event.Interest = []
                    var flags: POSIX.Kernel.Event.Options = []
                    for raw in events.prefix(count) {
                        if raw.filter == .user {
                            woken = true
                            continue
                        }
                        if raw.filter == .read { ready.insert(.read) }
                        if raw.filter == .write { ready.insert(.write) }
                        if raw.filter == .vnode { ready.formUnion(POSIX.Kernel.Event.Interest(raw.fflags)) }
                        if raw.flags.contains(.eof) {
                            flags.insert(.hangup)
                            if raw.filter == .read { flags.insert(.hangup(.read)) }
                            if raw.filter == .write { flags.insert(.hangup(.write)) }
                        }
                        if raw.flags.contains(.error) { flags.insert(.error) }
                    }

                    if woken { return .woken }
                    if !ready.isEmpty || !flags.isEmpty { return .ready(ready, flags) }
                    if let deadline, deadline.remaining(at: Clock.Continuous.now) == .zero { return .expired }
                }
            }
        }

    #elseif os(Linux)

        import Cardinal
        import Linux_Kernel

        extension POSIX.Kernel.Event.Wait {

            package final class State {

                let epoll: Linux.Kernel.Event.Poll

                var eventfd: Linux.Kernel.Event.Descriptor

                init(epoll: consuming Linux.Kernel.Event.Poll, eventfd: consuming Linux.Kernel.Event.Descriptor) {
                    self.epoll = epoll
                    self.eventfd = eventfd
                }
            }
        }

        extension POSIX.Kernel.Event.Wait.State {

            static let token = Linux.Kernel.Event.Poll.Data(_unchecked: 1)

            static func make() throws(POSIX.Kernel.Event.Driver.Error) -> (
                POSIX.Kernel.Event.Wait.State, POSIX.Kernel.Wakeup.Channel
            ) {
                let epoll: Linux.Kernel.Event.Poll
                do throws(Linux.Kernel.Event.Poll.Error) {
                    epoll = try Linux.Kernel.Event.Poll()
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                let eventfd: Linux.Kernel.Event.Descriptor
                do throws(Linux.Kernel.Event.Descriptor.Error) {
                    eventfd = try Linux.Kernel.Event.Descriptor.create(flags: .cloexec | .nonblock)
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                let signal: @Sendable () -> Void
                do throws(Linux.Kernel.Event.Poll.Error) {
                    signal = try epoll.wakeup(eventfd: eventfd)
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }

                return (
                    POSIX.Kernel.Event.Wait.State(epoll: epoll, eventfd: eventfd),
                    POSIX.Kernel.Wakeup.Channel(signal: signal)
                )
            }

            func wait(
                for interest: POSIX.Kernel.Event.Interest,
                on descriptor: borrowing POSIX.Kernel.Descriptor,
                until deadline: Clock.Continuous.Deadline?
            ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Wait.Outcome {
                let event = Linux.Kernel.Event.Poll.Event(
                    events: Linux.Kernel.Event.Poll.Events(interest: Linux.Kernel.Event.Interest(interest)),
                    data: Self.token
                )
                do throws(Linux.Kernel.Event.Poll.Error) {
                    try epoll.add(fd: descriptor, event: event)
                } catch {
                    throw POSIX.Kernel.Event.Driver.Error(error)
                }
                defer { try? epoll.remove(fd: descriptor) }

                var events = [Linux.Kernel.Event.Poll.Event](
                    repeating: Linux.Kernel.Event.Poll.Event(events: .init(rawValue: 0)),
                    count: 2
                )
                while true {
                    let timeout = deadline.flatMap { $0.remaining(at: Clock.Continuous.now) }
                    let count: Int
                    do throws(Linux.Kernel.Event.Poll.Error) {
                        count = Int(bitPattern: try epoll.poll(events: &events, timeout: timeout))
                    } catch {
                        if case .interrupted = error { continue }
                        throw POSIX.Kernel.Event.Driver.Error(error)
                    }

                    var woken = false
                    var ready: POSIX.Kernel.Event.Interest = []
                    var flags: POSIX.Kernel.Event.Options = []
                    for raw in events.prefix(count) {
                        if raw.data == Self.token {
                            let (interest, options) = POSIX.Kernel.Event.Source.normalize(raw.events)
                            ready.formUnion(interest)
                            flags.formUnion(options)
                        } else {
                            woken = true
                        }
                    }

                    if woken {
                        do throws(Linux.Kernel.Event.Descriptor.Error) {
                            _ = try eventfd.read()
                        } catch {
                            guard case .wouldBlock = error else { throw POSIX.Kernel.Event.Driver.Error(error) }
                        }
                        return .woken
                    }
                    if !ready.isEmpty || !flags.isEmpty { return .ready(ready, flags) }
                    if let deadline, deadline.remaining(at: Clock.Continuous.now) == .zero { return .expired }
                }
            }
        }

    #endif
#endif
