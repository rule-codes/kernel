#if os(Windows)
    internal import Cardinal
    public import Clock
    internal import Memory
    internal import Tagged
    internal import Microsoft_Windows_32_Kernel
    internal import Microsoft_Windows_32_Kernel_Clock
    internal import Microsoft_Windows_32_Kernel_IO
    internal import Microsoft_Windows_32_Kernel_Socket

    extension Windows.Kernel.Completion {

        @safe
        package final class State {
            typealias Port = Microsoft.Windows.`32`.Kernel.IO.Completion.Port
            typealias Socket = Microsoft.Windows.`32`.Kernel.Socket

            private let port: Microsoft.Windows.`32`.Kernel.Descriptor
            private let capacity: Int
            private let overlapped: UnsafeMutablePointer<Port.Overlapped>
            private let batch: UnsafeMutableBufferPointer<Port.Entry>

            private var records: [Record?]
            private var free: [Int]
            private var slots: [Windows.Kernel.Completion.Token: Int] = [:]
            private var ready: [Windows.Kernel.Completion.Event] = []
            private var taken: [Windows.Kernel.Completion.Token: Accepting] = [:]
            private var functions: Socket.Overlapped.Extension?
            private var started: UInt = 0
            private var leaked = false
            private(set) var entries: UInt64 = 0

            init(capacity: Int) throws(Windows.Kernel.Completion.Error) {
                do throws(Port.Error) {
                    self.port = try Port.create(threads: 1)
                } catch {
                    throw .platform(Self.code(error))
                }
                self.capacity = capacity
                unsafe self.overlapped = .allocate(capacity: capacity)
                unsafe self.overlapped.initialize(repeating: Port.Overlapped(), count: capacity)
                unsafe self.batch = .allocate(capacity: min(capacity, 64))
                unsafe self.batch.initialize(repeating: Port.Entry())
                self.records = Array(repeating: nil, count: capacity)
                self.free = Array((0..<capacity).reversed())
            }

            deinit {
                guard !leaked else { return }
                unsafe overlapped.deallocate()
                unsafe batch.deallocate()
            }
        }
    }

    extension Windows.Kernel.Completion.State {

        struct Record {
            let token: Windows.Kernel.Completion.Token
            let cancel: Port.Cancel.Pending
            let step: Step
        }

        enum Step {
            case transfer
            case accept(Accepting)
            case connect(Socket.Overlapped.Handle)
        }

        @safe
        final class Accepting {
            var socket: Socket.Descriptor?
            let buffer: UnsafeMutableRawBufferPointer
            let listener: Socket.Overlapped.Handle

            @unsafe
            init(
                socket: consuming Socket.Descriptor,
                buffer: UnsafeMutableRawBufferPointer,
                listener: Socket.Overlapped.Handle
            ) {
                self.socket = consume socket
                unsafe self.buffer = buffer
                self.listener = listener
            }

            deinit {
                unsafe buffer.deallocate()
            }
        }

        struct Tally {
            var end: Windows.Kernel.Completion.Wait.End = []
            var delivered: UInt = 0
        }
    }

    extension Windows.Kernel.Completion.State {

        func signal() -> @Sendable () -> Void {
            unsafe Port.wakeup(port)
        }

        func attach(_ file: borrowing Microsoft.Windows.`32`.Kernel.Descriptor) throws(Windows.Kernel.Completion.Error) {
            do throws(Port.Error) {
                try Port.associate(port, handle: file, key: .zero)
            } catch {
                throw .platform(Self.code(error))
            }
        }

        func attach(_ socket: borrowing Socket.Descriptor) throws(Windows.Kernel.Completion.Error) {
            do throws(Port.Error) {
                try Socket.Overlapped.associate(socket, port: port, key: .zero)
            } catch {
                throw .platform(Self.code(error))
            }
        }

        func accepted(_ token: Windows.Kernel.Completion.Token) -> Socket.Descriptor? {
            guard let accepting = taken.removeValue(forKey: token) else { return nil }
            return accepting.socket.take()
        }
    }

    extension Windows.Kernel.Completion.State {

        func submit(_ submission: Windows.Kernel.Completion.Submission) throws(Windows.Kernel.Completion.Error) {
            switch submission.opcode {
            case .noOperation:
                complete(submission.token, Windows.Kernel.Completion.Event.Result(bytes: 0))

            case .cancel(let target):
                let found = slots[target].flatMap { records[$0] }.map { $0.cancel.status } ?? false
                complete(
                    submission.token,
                    found
                        ? Windows.Kernel.Completion.Event.Result(bytes: 0)
                        : Windows.Kernel.Completion.Event.Result(failure: .win32(Self.notFound))
                )

            default:
                throw .invalidDescriptor
            }
        }

        func submit(
            _ submission: Windows.Kernel.Completion.Submission,
            file: borrowing Microsoft.Windows.`32`.Kernel.Descriptor
        ) throws(Windows.Kernel.Completion.Error) {
            switch submission.opcode {
            case .read(let address, let length, let offset):
                let slot = try claim()
                let pointer = unsafe overlapped + slot
                unsafe pointer.pointee.offset = offset.underlying
                let buffer = unsafe UnsafeMutableRawBufferPointer(
                    start: UnsafeMutableRawPointer(address),
                    count: Self.count(length)
                )
                do throws(Port.Error) {
                    _ = try unsafe Port.read(file, into: buffer, overlapped: pointer)
                } catch {
                    fail(slot, submission.token, Self.code(error))
                    return
                }
                begin(slot, Record(token: submission.token, cancel: unsafe Port.Cancel.pending(file, overlapped: pointer), step: .transfer))

            case .write(let address, let length, let offset):
                let slot = try claim()
                let pointer = unsafe overlapped + slot
                unsafe pointer.pointee.offset = offset.underlying
                let buffer = unsafe UnsafeRawBufferPointer(
                    start: UnsafeRawPointer(address),
                    count: Self.count(length)
                )
                do throws(Port.Error) {
                    _ = try unsafe Port.write(file, from: buffer, overlapped: pointer)
                } catch {
                    fail(slot, submission.token, Self.code(error))
                    return
                }
                begin(slot, Record(token: submission.token, cancel: unsafe Port.Cancel.pending(file, overlapped: pointer), step: .transfer))

            case .noOperation, .cancel:
                try submit(submission)

            case .accept, .connect, .send, .receive:
                throw .invalidDescriptor
            }
        }

        func submit(
            _ submission: Windows.Kernel.Completion.Submission,
            socket: borrowing Socket.Descriptor
        ) throws(Windows.Kernel.Completion.Error) {
            let handle = Socket.Overlapped.Handle(socket)
            switch submission.opcode {
            case .receive(let address, let length):
                let slot = try claim()
                let pointer = unsafe overlapped + slot
                let buffer = unsafe UnsafeMutableRawBufferPointer(
                    start: UnsafeMutableRawPointer(address),
                    count: Self.count(length)
                )
                do throws(Socket.Error) {
                    _ = try unsafe Socket.Overlapped.receive(socket, into: buffer, overlapped: pointer)
                } catch {
                    fail(slot, submission.token, Self.code(error))
                    return
                }
                begin(slot, Record(token: submission.token, cancel: unsafe Socket.Overlapped.cancel(handle, overlapped: pointer), step: .transfer))

            case .send(let address, let length):
                let slot = try claim()
                let pointer = unsafe overlapped + slot
                let buffer = unsafe UnsafeRawBufferPointer(
                    start: UnsafeRawPointer(address),
                    count: Self.count(length)
                )
                do throws(Socket.Error) {
                    _ = try unsafe Socket.Overlapped.send(socket, from: buffer, overlapped: pointer)
                } catch {
                    fail(slot, submission.token, Self.code(error))
                    return
                }
                begin(slot, Record(token: submission.token, cancel: unsafe Socket.Overlapped.cancel(handle, overlapped: pointer), step: .transfer))

            case .accept(let family):
                let slot = try claim()
                let pointer = unsafe overlapped + slot
                let buffer = UnsafeMutableRawBufferPointer.allocate(
                    byteCount: Socket.Overlapped.Accept.reserved,
                    alignment: 16
                )
                let accepting: Accepting
                do throws(Windows.Kernel.Completion.Error) {
                    let functions = try load(socket)
                    let made: Socket.Descriptor
                    do throws(Socket.Error) {
                        made = try Socket.Overlapped.create(family: family, type: .stream)
                    } catch {
                        throw .platform(Self.code(error))
                    }
                    try attach(made)
                    do throws(Socket.Error) {
                        _ = try unsafe functions.accept(socket, made, into: buffer, overlapped: pointer)
                    } catch {
                        throw .platform(Self.code(error))
                    }
                    accepting = unsafe Accepting(socket: made, buffer: buffer, listener: handle)
                } catch {
                    unsafe buffer.deallocate()
                    guard case .platform(let code) = error else { throw error }
                    fail(slot, submission.token, code)
                    return
                }
                begin(slot, Record(token: submission.token, cancel: unsafe Socket.Overlapped.cancel(handle, overlapped: pointer), step: .accept(accepting)))

            case .connect(let address):
                let slot = try claim()
                let pointer = unsafe overlapped + slot
                do throws(Windows.Kernel.Completion.Error) {
                    let functions = try load(socket)
                    do throws(Socket.Error) {
                        _ = try unsafe functions.connect(socket, to: address, overlapped: pointer)
                    } catch {
                        throw .platform(Self.code(error))
                    }
                } catch {
                    guard case .platform(let code) = error else { throw error }
                    fail(slot, submission.token, code)
                    return
                }
                begin(slot, Record(token: submission.token, cancel: unsafe Socket.Overlapped.cancel(handle, overlapped: pointer), step: .connect(handle)))

            case .noOperation, .cancel:
                try submit(submission)

            case .read, .write:
                throw .invalidDescriptor
            }
        }

        func flush() -> Windows.Kernel.Completion.Submission.Count {
            let count = started
            started = 0
            return .init(_unchecked: Cardinal(count))
        }
    }

    extension Windows.Kernel.Completion.State {

        func drain(
            _ visitor: (Windows.Kernel.Completion.Event) -> Void
        ) -> Windows.Kernel.Completion.Event.Count {
            var tally = Tally()
            deliver(into: &tally, visitor)
            do throws(Windows.Kernel.Completion.Error) {
                try dequeue(timeout: 0, into: &tally, visitor)
            } catch {
            }
            return .init(_unchecked: Cardinal(tally.delivered))
        }

        func wait(
            until deadline: Clock.Continuous.Deadline,
            _ visitor: (Windows.Kernel.Completion.Event) -> Void
        ) throws(Windows.Kernel.Completion.Error) -> Windows.Kernel.Completion.Wait.End {
            var tally = Tally()
            deliver(into: &tally, visitor)
            var timeout = tally.delivered > 0 ? 0 : Self.milliseconds(until: deadline)
            while true {
                try dequeue(timeout: timeout, into: &tally, visitor)
                if tally.delivered > 0 { tally.end.insert(.completions) }
                if Self.passed(deadline) { tally.end.insert(.deadline) }
                if !tally.end.isEmpty { return tally.end }
                timeout = Self.milliseconds(until: deadline)
            }
        }

        func teardown() {
            for record in records {
                record?.cancel.callAsFunction()
            }
            var rounds = 0
            while records.contains(where: { $0 != nil }), rounds < 50 {
                rounds += 1
                var tally = Tally()
                do throws(Windows.Kernel.Completion.Error) {
                    try dequeue(timeout: 100, into: &tally) { _ in }
                } catch {
                    break
                }
            }
            leaked = records.contains(where: { $0 != nil })
            ready.removeAll()
            taken.removeAll()
        }
    }

    extension Windows.Kernel.Completion.State {

        private func claim() throws(Windows.Kernel.Completion.Error) -> Int {
            guard let slot = free.popLast() else { throw .submissionQueueFull }
            unsafe (overlapped + slot).pointee = Port.Overlapped()
            return slot
        }

        private func begin(_ slot: Int, _ record: Record) {
            records[slot] = record
            slots[record.token] = slot
            started += 1
        }

        private func release(_ slot: Int) {
            if let token = records[slot]?.token, slots[token] == slot {
                slots[token] = nil
            }
            records[slot] = nil
            free.append(slot)
        }

        private func fail(_ slot: Int, _ token: Windows.Kernel.Completion.Token, _ code: Error::Error.Code) {
            free.append(slot)
            complete(token, Windows.Kernel.Completion.Event.Result(failure: code))
        }

        private func complete(_ token: Windows.Kernel.Completion.Token, _ result: Windows.Kernel.Completion.Event.Result) {
            ready.append(Windows.Kernel.Completion.Event(token: token, result: result))
            started += 1
        }

        private func load(_ socket: borrowing Socket.Descriptor) throws(Windows.Kernel.Completion.Error) -> Socket.Overlapped.Extension {
            if let functions { return functions }
            do throws(Socket.Error) {
                let loaded = try Socket.Overlapped.Extension.load(socket)
                functions = loaded
                return loaded
            } catch {
                throw .platform(Self.code(error))
            }
        }

        private func deliver(into tally: inout Tally, _ visitor: (Windows.Kernel.Completion.Event) -> Void) {
            guard !ready.isEmpty else { return }
            let events = ready
            ready.removeAll(keepingCapacity: true)
            for event in events {
                tally.delivered += 1
                visitor(event)
            }
        }

        private func dequeue(
            timeout: UInt32,
            into tally: inout Tally,
            _ visitor: (Windows.Kernel.Completion.Event) -> Void
        ) throws(Windows.Kernel.Completion.Error) {
            entries += 1
            let count: Cardinal
            do throws(Port.Error) {
                count = try unsafe Port.Dequeue.batch(port, entries: batch, timeout: timeout)
            } catch {
                throw .platform(Self.code(error))
            }
            for index in 0..<Int(UInt(count)) {
                let entry = unsafe batch[index]
                guard let pointer = unsafe entry.overlapped else {
                    tally.end.insert(.wakeup)
                    continue
                }
                let slot = unsafe pointer - overlapped
                guard slot >= 0, slot < capacity, let record = records[slot] else { continue }
                let status = unsafe pointer.pointee.status
                let bytes = entry.bytes.transferred.underlying
                release(slot)
                let event = Windows.Kernel.Completion.Event(
                    token: record.token,
                    result: finish(record, status: status, bytes: bytes)
                )
                tally.delivered += 1
                visitor(event)
            }
        }

        private func finish(
            _ record: Record,
            status: Port.Dequeue.Status,
            bytes: Int64
        ) -> Windows.Kernel.Completion.Event.Result {
            if case .platform(let error) = status {
                if case .accept(let accepting) = record.step {
                    _ = accepting.socket.take()
                }
                return Windows.Kernel.Completion.Event.Result(failure: error.code)
            }
            switch record.step {
            case .transfer:
                return Windows.Kernel.Completion.Event.Result(bytes: UInt32(clamping: bytes))

            case .accept(let accepting):
                guard let socket = accepting.socket.take() else {
                    preconditionFailure("An accept holds its socket until it completes")
                }
                do throws(Socket.Error) {
                    try Socket.Overlapped.Accept.finish(socket, listener: accepting.listener)
                } catch {
                    return Windows.Kernel.Completion.Event.Result(failure: Self.code(error))
                }
                accepting.socket = consume socket
                taken[record.token] = accepting
                return Windows.Kernel.Completion.Event.Result(bytes: 0)

            case .connect(let handle):
                do throws(Socket.Error) {
                    try Socket.Overlapped.Connect.finish(handle)
                } catch {
                    return Windows.Kernel.Completion.Event.Result(failure: Self.code(error))
                }
                return Windows.Kernel.Completion.Event.Result(bytes: 0)
            }
        }
    }

    extension Windows.Kernel.Completion.State {

        static let notFound: UInt32 = 1168

        static let timedOut: UInt32 = 258

        static let infinite: UInt32 = 0xFFFF_FFFF

        static func count(_ length: Memory.Address.Count) -> Int {
            let bytes = UInt(length.underlying)
            precondition(bytes <= UInt(Int32.max), "A completion moves at most Int32.max bytes: \(bytes)")
            return Int(bytes)
        }

        static func code(_ error: Port.Error) -> Error::Error.Code {
            switch error {
            case .create(let code), .associate(let code), .dequeue(let code), .post(let code),
                .read(let code), .write(let code), .result(let code), .notification(let code):
                code
            case .timeout:
                .win32(timedOut)
            }
        }

        static func code(_ error: Socket.Error) -> Error::Error.Code {
            switch error {
            case .platform(let error): error.code
            }
        }

        static func passed(_ deadline: Clock.Continuous.Deadline) -> Bool {
            guard let instant = deadline.instant else { return false }
            return Clock.Continuous.now.offset >= instant.offset
        }

        static func milliseconds(until deadline: Clock.Continuous.Deadline) -> UInt32 {
            guard let instant = deadline.instant else { return infinite }
            let remaining = instant.offset - Clock.Continuous.now.offset
            guard remaining > .zero else { return 0 }
            let (seconds, attoseconds) = remaining.components
            let whole = seconds.multipliedReportingOverflow(by: 1000)
            guard !whole.overflow else { return infinite - 1 }
            let total = whole.partialValue + (attoseconds + 999_999_999_999_999) / 1_000_000_000_000_000
            return UInt32(clamping: min(total, Int64(infinite - 1)))
        }
    }
#endif
