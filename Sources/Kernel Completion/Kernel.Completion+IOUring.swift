#if os(Linux)

    import Kernel_Core

    import Kernel_Event
    import Linux_Kernel_IO_Uring

    extension POSIX.Kernel.Completion.Error {
        fileprivate init(_ uringError: Linux.Kernel.IO.Uring.Error) {
            switch uringError {
            case .setup(let code): self = .platform(code)
            case .enter(let code): self = .platform(code)
            case .register(let code): self = .platform(code)
            case .interrupted: self = .platform(.EINTR)
            }
        }

        fileprivate init(_ wakeupError: Linux.Kernel.IO.Uring.Wakeup.Error) {
            switch wakeupError {
            case .eventfd(let code): self = .platform(code)
            case .register(let code): self = .platform(code)
            }
        }
    }

    extension Linux.Kernel.IO.Uring.Length {

        fileprivate init(_ count: Memory.Address.Count) {
            let raw = count.underlying.rawValue
            precondition(
                raw <= UInt(UInt32.max),
                "io_uring length exceeds UInt32 range: \(raw)"
            )
            self.init(UInt32(raw))
        }
    }

    extension POSIX.Kernel.Completion.Event.Options {

        fileprivate init(_ options: Linux.Kernel.IO.Uring.Completion.Queue.Entry.Options) {
            self.init(rawValue: options.rawValue)
        }
    }

    extension Linux.Kernel.IO.Uring.Offset {

        fileprivate init(_ offset: POSIX.Kernel.File.Offset?) {
            if let offset {
                self.init(UInt64(bitPattern: offset.underlying))
            } else {
                self.init(UInt64.max)
            }
        }
    }

    extension Linux.Kernel.IO.Uring.Operation.Data {

        fileprivate init(_ token: POSIX.Kernel.Completion.Token) {
            self.init(_unchecked: token.underlying)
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

    private final class UringState {
        private var uring: Linux.Kernel.IO.Uring
        private let cqCapacity: Linux.Kernel.IO.Uring.Completion.Count

        init(
            uring: consuming Linux.Kernel.IO.Uring,
            cqCapacity: Linux.Kernel.IO.Uring.Completion.Count
        ) {
            self.uring = consume uring
            self.cqCapacity = cqCapacity
        }
    }

    extension UringState {

        func enqueue(
            _ submission: POSIX.Kernel.Completion.Submission,
            target: borrowing POSIX.Kernel.Descriptor
        ) throws(POSIX.Kernel.Completion.Error) {
            try Self.enqueue(into: &uring, submission, target: target)
        }

        private static func enqueue(
            into uring: inout Linux.Kernel.IO.Uring,
            _ submission: POSIX.Kernel.Completion.Submission,
            target: borrowing POSIX.Kernel.Descriptor
        ) throws(POSIX.Kernel.Completion.Error) {
            guard uring.hasCapacity else {
                throw .submissionQueueFull
            }

            let data = Linux.Kernel.IO.Uring.Operation.Data(submission.token)
            let uringTarget = Linux.Kernel.IO.Uring.Target(descriptor: target)

            switch submission.opcode {
            case .noOperation:
                uring.next.entry.nop(data: data)

            case .read(let address, let length, let offset):
                unsafe uring.next.entry.read(
                    target: uringTarget,
                    buffer: unsafe UnsafeMutableRawPointer(address),
                    length: .init(length),
                    offset: .init(offset),
                    data: data
                )

            case .write(let address, let length, let offset):
                unsafe uring.next.entry.write(
                    target: uringTarget,
                    buffer: unsafe UnsafeRawPointer(address),
                    length: .init(length),
                    offset: .init(offset),
                    data: data
                )

            case .close:
                uring.next.entry.close(target: uringTarget, data: data)

            case .accept:
                unsafe uring.next.entry.accept(
                    target: uringTarget,
                    addr: nil,
                    length: nil,
                    data: data,
                    flags: []
                )

            case .synchronize:
                uring.next.entry.fsync(
                    target: uringTarget,
                    scope: .all,
                    data: data
                )

            case .cancel(let targetToken):
                uring.next.entry.cancel(
                    target: Linux.Kernel.IO.Uring.Operation.Data(targetToken),
                    data: data
                )

            case .send(let address, let length):
                unsafe uring.next.entry.send(
                    target: uringTarget,
                    buffer: unsafe UnsafeRawPointer(address),
                    length: .init(length),
                    data: data,
                    flags: []
                )

            case .receive(let address, let length):
                unsafe uring.next.entry.recv(
                    target: uringTarget,
                    buffer: unsafe UnsafeMutableRawPointer(address),
                    length: .init(length),
                    data: data,
                    flags: []
                )

            case .connect(let address, let length):
                unsafe uring.next.entry.connect(
                    target: uringTarget,
                    address: UnsafePointer<POSIX.Kernel.Socket.Address.Storage>(
                        unsafe UnsafeMutableRawPointer(address).assumingMemoryBound(
                            to: POSIX.Kernel.Socket.Address.Storage.self
                        )
                    ),
                    length: UInt32(clamping: Int(clamping: length)),
                    data: data
                )

            case .readiness(let events):

                uring.next.entry.poll(
                    target: uringTarget,
                    events: Linux.Kernel.Event.Poll.Events(
                        interest: Linux.Kernel.Event.Interest(events)
                    ),
                    delivery: .single,
                    trigger: .edge,
                    data: data
                )
            }

            if submission.flags.contains(.linked) {
                uring.next.entry.flags.insert(.ioLink)
            }
            if submission.flags.contains(.drain) {
                uring.next.entry.flags.insert(.ioDrain)
            }
            if submission.flags.contains(.fixedFile) {
                uring.next.entry.flags.insert(.fixedFile)
            }
            if submission.flags.contains(.bufferSelect) {
                uring.next.entry.flags.insert(.bufferSelect)

            }

            uring.advance()
        }

        func flush() throws(POSIX.Kernel.Completion.Error) -> POSIX.Kernel.Completion.Submission.Count {
            let flushed = uring.flush()
            guard flushed > .zero else { return .zero }

            do throws(Linux.Kernel.IO.Uring.Error) {
                _ = try uring.enter(
                    toSubmit: flushed,
                    minComplete: .zero,
                    flags: []
                )
            } catch {
                throw POSIX.Kernel.Completion.Error(error)
            }

            return flushed.retag(POSIX.Kernel.Completion.Submission.self)
        }

        func drain(
            _ visitor: (POSIX.Kernel.Completion.Event) -> Void
        ) -> POSIX.Kernel.Completion.Event.Count {
            let l1Count = uring.drain(limit: cqCapacity) { cqe in

                let rawResult: Int32
                if cqe.isSuccess {
                    guard let transferred = cqe.bytes.transferred else {
                        preconditionFailure("A successful completion carries a transferred byte count")
                    }
                    rawResult = Int32(transferred)
                } else {
                    guard let posix = cqe.errorCode?.posix else {
                        preconditionFailure("A failed completion carries a POSIX error code")
                    }
                    rawResult = -posix
                }

                visitor(
                    POSIX.Kernel.Completion.Event(
                        token: cqe.data.retag(POSIX.Kernel.Completion.self),
                        result: POSIX.Kernel.Completion.Event.Result(rawValue: rawResult),

                        flags: POSIX.Kernel.Completion.Event.Options(cqe.flags)
                    )
                )
            }
            return l1Count.retag(POSIX.Kernel.Completion.Event.self)
        }

        func teardown() {

        }
    }

    extension POSIX.Kernel.Completion {

        public static func iouring(
            entries: Linux.Kernel.IO.Uring.Submission.Count = .init(_unchecked: Cardinal(256))
        ) throws(Error) -> POSIX.Kernel.Completion {

            var params = Linux.Kernel.IO.Uring.Params()
            let ring = try createRing(entries: entries, params: &params)

            var wakeupResult: Linux.Kernel.IO.Uring.Wakeup.Result
            do throws(Linux.Kernel.IO.Uring.Wakeup.Error) {
                wakeupResult = try ring.createWakeup()
            } catch {
                throw Error(error)
            }

            let wakeup = POSIX.Kernel.Wakeup.Channel(signal: wakeupResult.signal)
            let eventfd = wakeupResult.eventfd()

            let state = UringState(
                uring: consume ring,
                cqCapacity: params.cqEntries
            )

            let driver = Driver(
                submit: {
                    (submission: Submission, target: borrowing POSIX.Kernel.Descriptor) throws(Error) in
                    try state.enqueue(submission, target: target)
                },
                flush: { () throws(Error) -> Submission.Count in
                    try state.flush()
                },
                drain: { (visitor: (Event) -> Void) -> Event.Count in
                    state.drain(visitor)
                },
                close: {
                    state.teardown()
                },
                overflowCount: { .zero }

            )

            return POSIX.Kernel.Completion(
                driver: consume driver,
                wakeup: wakeup,
                notification: Notification(descriptor: POSIX.Kernel.Descriptor(consume eventfd)),
                capabilities: Capabilities(
                    multishot: true,
                    providedBuffers: true
                )
            )
        }

        private static func createRing(
            entries: Linux.Kernel.IO.Uring.Submission.Count,
            params: inout Linux.Kernel.IO.Uring.Params
        ) throws(Error) -> Linux.Kernel.IO.Uring {
            do throws(Linux.Kernel.IO.Uring.Error) {
                let fd = try Linux.Kernel.IO.Uring.setup(entries: entries, params: &params)
                return try Linux.Kernel.IO.Uring(descriptor: consume fd, params: params)
            } catch {
                throw Error(error)
            }
        }
    }

#endif
