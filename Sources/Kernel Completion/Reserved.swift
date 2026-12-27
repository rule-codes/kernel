#if os(Linux)

    import Kernel

    import Clock
    import Lock
    import POSIX_Kernel_File
    import Kernel_Event
    @_spi(Syscall) import Linux_Kernel

    extension POSIX.Kernel.Completion.Error {
        fileprivate init(_ uringError: Linux.Kernel.IO.Uring.Error) {
            self = .platform(uringError.code)
        }

        init(_ eventfdError: Linux.Kernel.Event.Descriptor.Error) {
            switch eventfdError {
            case .create(let code): self = .platform(code)
            case .read, .write, .wouldBlock: self = .platform(.EINVAL)
            }
        }
    }

    extension Linux.Kernel.IO.Uring.Length {

        fileprivate init(_ count: Memory.Address.Count) throws(POSIX.Kernel.Completion.Error) {
            guard let length = UInt32(exactly: UInt(bitPattern: Int(bitPattern: count))) else {
                throw .platform(.EINVAL)
            }
            self.init(length)
        }
    }

    extension Swift::UnsafeMutableRawPointer {

        fileprivate init(checking address: Memory.Address) throws(POSIX.Kernel.Completion.Error) {
            guard let pointer = unsafe Self(bitPattern: address.bitPattern) else {
                throw .platform(.EFAULT)
            }
            unsafe self = pointer
        }
    }

    extension POSIX.Kernel.Completion.Event.Options {

        fileprivate init(_ options: Linux.Kernel.IO.Uring.Completion.Queue.Entry.Options) {
            self = []
            if options.contains(.more) { insert(.more) }
            if options.contains(.notif) { insert(.notice) }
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

    extension Linux.Kernel.IO.Uring.Buffer.Group {

        fileprivate init(_ group: POSIX.Kernel.Completion.Buffer.Group) {
            self.init(rawValue: group.underlying)
        }
    }

    extension POSIX.Kernel.Completion.Buffer.Provided.Index {

        fileprivate init(_ index: Linux.Kernel.IO.Uring.Buffer.Index) {
            self.init(_unchecked: index.rawValue)
        }
    }

    extension Linux.Kernel.IO.Uring.Delivery {

        fileprivate init(_ flags: POSIX.Kernel.Completion.Submission.Options) {
            self = flags.contains(.multishot) ? .multishot : .single
        }
    }

    extension POSIX.Kernel.Completion.Submission {

        fileprivate var isSeries: Bool {
            switch opcode {
            case .accept, .receive: true
            default: false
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

    extension Linux.Kernel.Time.Specification {

        fileprivate static let never = Self(seconds: 1 << 40, nanoseconds: 0)

        fileprivate init(_ duration: Swift.Duration) {
            guard duration > .zero else {
                self.init(seconds: 0, nanoseconds: 0)
                return
            }
            let (seconds, attoseconds) = duration.components
            self.init(seconds: seconds, nanoseconds: attoseconds / 1_000_000_000)
        }
    }

    private enum Reserved {
    }

    private struct Link {
        var fired: Bool?
        var held: POSIX.Kernel.Completion.Event?
    }

    @safe
    private struct Fixed {
        let base: UnsafeMutableRawPointer
        let stride: UInt32
        let count: Memory.Pool.Count
    }

    private final class Ended: Sendable {
        // SAFETY: a lock, because a set ends on any task, in a deinit that cannot await, and the driver takes its memory on its own thread.
        private let pool = Lock<Memory.Allocator<Memory.Heap>.Pool?>(nil)
        // SAFETY: a lock, because a supply ends on any task, in a deinit that cannot await, and the driver unregisters it on its own thread.
        private let supplies = Lock<[Provision]>([])
        private let isWaiting = Atomic<Bool>(false)
    }

    private struct Tally {
        var end: POSIX.Kernel.Completion.Wait.End = []
        var delivered: UInt = 0
        var fires = 0
        var failedUpdates = 0
        var failure: POSIX.Kernel.Completion.Error?
    }

    @safe
    private final class UringState {
        private var uring: Linux.Kernel.IO.Uring
        private let cqCapacity: Linux.Kernel.IO.Uring.Completion.Count
        private let sqCapacity: UInt32
        private let wakeupSource: POSIX.Kernel.Wakeup.Source

        private let deadlineTime: UnsafeMutablePointer<Linux.Kernel.Time.Specification>
        private let linkTimes: UnsafeMutablePointer<Linux.Kernel.Time.Specification>

        private var wakeupArmed = false
        private var armed: Linux.Kernel.Time.Specification?
        private var staleFires = 0

        private var linkCounter: UInt64 = 0
        private var links: [UInt64: POSIX.Kernel.Completion.Token] = [:]
        private var awaiting: [POSIX.Kernel.Completion.Token: Link] = [:]

        private var fixed: Fixed?
        let ended = Ended()

        private var queued: UInt32 = 0
        private var unsubmitted: UInt32 = 0
        private(set) var entries: UInt64 = 0

        init(
            uring: consuming Linux.Kernel.IO.Uring,
            cqCapacity: Linux.Kernel.IO.Uring.Completion.Count,
            sqCapacity: UInt32,
            wakeupSource: POSIX.Kernel.Wakeup.Source
        ) {
            self.uring = consume uring
            self.cqCapacity = cqCapacity
            self.sqCapacity = sqCapacity
            self.wakeupSource = wakeupSource
            unsafe self.linkTimes = .allocate(capacity: Int(sqCapacity) + 1)
            unsafe self.deadlineTime = linkTimes + Int(sqCapacity)
        }

        deinit {
            unsafe linkTimes.deallocate()
        }
    }

    extension UringState {

        private func hasRoom(for count: UInt32) -> Bool {
            let used = UInt64(unsubmitted) + UInt64(UInt32(clamping: UInt(uring.pending)))
            return used + UInt64(count) + UInt64(Reserved.slots) <= UInt64(sqCapacity)
        }

        func enqueue(
            _ submission: POSIX.Kernel.Completion.Submission,
            target: borrowing POSIX.Kernel.Descriptor
        ) throws(POSIX.Kernel.Completion.Error) {
            guard submission.token.underlying < Reserved.floor else {
                throw .platform(.EINVAL)
            }
            if case .cancel(let target) = submission.opcode, target.underlying >= Reserved.floor {
                throw .platform(.EINVAL)
            }
            guard !submission.flags.contains(.multishot) || submission.isSeries else {
                throw .platform(.EINVAL)
            }
            guard hasRoom(for: submission.timeout == nil ? 1 : 2) else {
                throw .submissionQueueFull
            }

            if case .registered = submission.opcode { release() }
            try Self.prepare(into: &uring, submission, in: fixed, target: target)

            Self.mark(into: &uring, submission)
            uring.advance()
            queued += 1

            guard let timeout = submission.timeout else { return }

            linkCounter &+= 1
            // SAFETY: the kernel makes `sqCapacity` a power of two, so the masked counter is below it. At most half the
            // entries of a ring are timeouts, so a slot comes round again only after the kernel has read it.
            let time = unsafe linkTimes + Int(truncatingIfNeeded: linkCounter & UInt64(sqCapacity &- 1))
            unsafe time.pointee = Linux.Kernel.Time.Specification(timeout)

            let id = Reserved.floor | (linkCounter & Reserved.counted)
            links[id] = submission.token
            awaiting[submission.token] = Link()

            unsafe Self.link(into: &uring, time, id: id, isLinked: submission.flags.contains(.linked))
            uring.advance()
        }

        private static func mark(
            into uring: inout Linux.Kernel.IO.Uring,
            _ submission: POSIX.Kernel.Completion.Submission
        ) {
            if submission.flags.contains(.fixedFile) {
                uring.next.entry.flags.insert(.fixedFile)
            }
            if submission.flags.contains(.bufferSelect) {
                uring.next.entry.flags.insert(.bufferSelect)
            }
            if submission.flags.contains(.linked) || submission.timeout != nil {
                uring.next.entry.flags.insert(.ioLink)
            }
        }

        private static func link(
            into uring: inout Linux.Kernel.IO.Uring,
            _ time: UnsafeMutablePointer<Linux.Kernel.Time.Specification>,
            id: UInt64,
            isLinked: Bool
        ) {
            unsafe uring.next.entry.timeout(
                link: UnsafePointer(time),
                clock: .boottime,
                data: Linux.Kernel.IO.Uring.Operation.Data(_unchecked: id)
            )
            if isLinked {
                uring.next.entry.flags.insert(.ioLink)
            }
        }

        private static func prepare(
            into uring: inout Linux.Kernel.IO.Uring,
            _ submission: POSIX.Kernel.Completion.Submission,
            in fixed: Fixed?,
            target: borrowing POSIX.Kernel.Descriptor
        ) throws(POSIX.Kernel.Completion.Error) {
            let data = Linux.Kernel.IO.Uring.Operation.Data(submission.token)
            let uringTarget = Linux.Kernel.IO.Uring.Target(descriptor: target)

            switch submission.opcode {
            case .noOperation:
                uring.next.entry.nop(data: data)

            case .read(let address, let length, let offset):
                try unsafe uring.next.entry.read(
                    target: uringTarget,
                    buffer: UnsafeMutableRawPointer(checking: address),
                    length: .init(length),
                    offset: .init(offset),
                    data: data
                )

            case .write(let address, let length, let offset):
                try unsafe uring.next.entry.write(
                    target: uringTarget,
                    buffer: UnsafeRawPointer(UnsafeMutableRawPointer(checking: address)),
                    length: .init(length),
                    offset: .init(offset),
                    data: data
                )

            case .registered(let operation):
                guard let fixed, operation.slot < fixed.count else {
                    throw .invalidSlot
                }
                try prepare(into: &uring, operation, of: submission, in: fixed, target: target)

            case .close:
                uring.next.entry.close(target: uringTarget, data: data)

            case .accept:
                unsafe uring.next.entry.accept(
                    target: uringTarget,
                    addr: nil,
                    length: nil,
                    delivery: .init(submission.flags),
                    data: data,
                    flags: .closeOnExec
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
                try unsafe uring.next.entry.send(
                    target: uringTarget,
                    buffer: UnsafeRawPointer(UnsafeMutableRawPointer(checking: address)),
                    length: .init(length),
                    data: data,
                    flags: []
                )
                if submission.flags.contains(.pinned) {
                    uring.next.entry.opcode = .send.zero.copy
                }

            case .receive(_, let length) where !submission.flags.isDisjoint(with: [.multishot, .bufferSelect]):
                let delivery = Linux.Kernel.IO.Uring.Delivery(submission.flags)
                try uring.next.entry.recv(
                    target: uringTarget,
                    length: delivery == .multishot ? Linux.Kernel.IO.Uring.Length(UInt32(0)) : .init(length),
                    bufferGroup: .init(submission.bufferGroup),
                    delivery: delivery,
                    data: data,
                    flags: []
                )

            case .receive(let address, let length):
                try unsafe uring.next.entry.recv(
                    target: uringTarget,
                    buffer: UnsafeMutableRawPointer(checking: address),
                    length: .init(length),
                    data: data,
                    flags: []
                )

            case .connect(let address, let length):
                try unsafe uring.next.entry.connect(
                    target: uringTarget,
                    address: UnsafePointer<POSIX.Kernel.Socket.Address.Storage>(
                        UnsafeMutableRawPointer(checking: address).assumingMemoryBound(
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

        }
    }

    extension UringState {

        private static func prepare(
            into uring: inout Linux.Kernel.IO.Uring,
            _ operation: POSIX.Kernel.Completion.Buffer.Registered.Operation,
            of submission: POSIX.Kernel.Completion.Submission,
            in fixed: Fixed,
            target: borrowing POSIX.Kernel.Descriptor
        ) throws(POSIX.Kernel.Completion.Error) {
            let data = Linux.Kernel.IO.Uring.Operation.Data(submission.token)
            let uringTarget = Linux.Kernel.IO.Uring.Target(descriptor: target)
            let slot = UInt16(truncatingIfNeeded: Int(bitPattern: operation.slot))
            let index = Linux.Kernel.IO.Uring.Buffer.Index(slot)

            switch operation {
            case .read(_, let length, let offset):
                try unsafe uring.next.entry.read(
                    target: uringTarget,
                    buffer: fixed.pointer(at: slot),
                    length: .init(length),
                    offset: .init(offset),
                    bufferIndex: index,
                    data: data
                )

            case .write(_, let length, let offset):
                try unsafe uring.next.entry.write(
                    target: uringTarget,
                    buffer: UnsafeRawPointer(fixed.pointer(at: slot)),
                    length: .init(length),
                    offset: .init(offset),
                    bufferIndex: index,
                    data: data
                )
            }
        }

        func register(
            base: Memory.Address,
            stride: Memory.Address.Count,
            count: Memory.Pool.Count
        ) throws(POSIX.Kernel.Completion.Error) {
            release()
            guard
                let slots = UInt16(exactly: Int(bitPattern: count)),
                let length = UInt32(exactly: Int(bitPattern: stride))
            else {
                throw .platform(.EINVAL)
            }
            let layout = try unsafe Fixed(base: UnsafeMutableRawPointer(checking: base), stride: length, count: count)
            let segments = unsafe (0..<slots).map { index in
                // SAFETY: `index` is below `count`, so the segment lies inside the region of `count * stride` bytes.
                unsafe ISO.`9945`.Kernel.IO.Vector.Segment(
                    base: layout.pointer(at: index),
                    length: Cardinal(UInt(layout.stride))
                )
            }
            do throws(Linux.Kernel.IO.Uring.Error) {
                try segments.withUnsafeBufferPointer { pointer throws(Linux.Kernel.IO.Uring.Error) in
                    try unsafe uring.register(buffers: pointer)
                }
            } catch {
                throw POSIX.Kernel.Completion.Error(error)
            }
            fixed = layout
        }

        private func release() {
            for provision in ended.provisions() {
                do throws(Linux.Kernel.IO.Uring.Error) {
                    try uring.unregister(group: provision.group)
                } catch {
                }
            }
            guard fixed != nil, let pool = ended.take() else { return }
            fixed = nil
            do throws(Linux.Kernel.IO.Uring.Error) {
                try uring.unregisterBuffers()
            } catch {
            }
            _ = consume pool
        }
    }

    @safe
    private struct Slots: ~Copyable {
        var ring: Linux.Kernel.IO.Uring.Buffer.Ring
        let base: UnsafeMutableRawPointer
        let size: UInt32

        deinit {
            unsafe base.deallocate()
        }
    }

    private final class Provision: Sendable {
        let group: Linux.Kernel.IO.Uring.Buffer.Group
        // SAFETY: a lock, because buffers are given back from any task and the ring's tail may be written by one at a time.
        private let slots: Lock<Slots>

        init(group: Linux.Kernel.IO.Uring.Buffer.Group, slots: consuming sending Slots) {
            self.group = group
            self.slots = Lock(slots)
        }
    }

    extension UringState {

        func provide(
            group: POSIX.Kernel.Completion.Buffer.Group,
            count: Memory.Pool.Count,
            size: Memory.Address.Count
        ) throws(POSIX.Kernel.Completion.Error) -> POSIX.Kernel.Completion.Buffer.Supply.Ring {
            release()
            guard
                let entries = UInt16(exactly: Int(bitPattern: count)),
                let ringCount = Linux.Kernel.IO.Uring.Buffer.Ring.Count(entries),
                let length = UInt32(exactly: Int(bitPattern: size)),
                length > 0
            else {
                throw .platform(.EINVAL)
            }

            let ring: Linux.Kernel.IO.Uring.Buffer.Ring
            do throws(Linux.Kernel.IO.Uring.Error) {
                ring = try Linux.Kernel.IO.Uring.Buffer.Ring(entries: ringCount)
            } catch {
                throw POSIX.Kernel.Completion.Error(error)
            }
            let alignment = Int(bitPattern: Memory.Page.size)
            let base = UnsafeMutableRawPointer.allocate(byteCount: Int(entries) * Int(length), alignment: alignment)
            let address = unsafe Memory.Address(base)
            let provision = unsafe Provision(
                group: Linux.Kernel.IO.Uring.Buffer.Group(group),
                slots: Slots(ring: ring, base: base, size: length)
            )
            provision.fill(entries)

            do throws(Linux.Kernel.IO.Uring.Error) {
                try provision.register(with: uring)
            } catch {
                throw POSIX.Kernel.Completion.Error(error)
            }

            var exhausted: Int32 = 0
            if let code = Error::Error.Code.ENOBUFS.posix {
                exhausted = 0 &- code
            }

            return POSIX.Kernel.Completion.Buffer.Supply.Ring(
                base: address,
                length: length,
                count: count,
                exhausted: POSIX.Kernel.Completion.Event.Result(rawValue: exhausted),
                recycle: { index in
                    provision.recycle(index.underlying)
                },
                end: { [ended] in ended.put(provision) }
            )
        }
    }

    extension UringState {

        private func armWakeup() {
            guard !wakeupArmed else { return }
            Self.poll(into: &uring, wakeupSource.descriptor)
            uring.advance()
            wakeupArmed = true
        }

        private static func poll(
            into uring: inout Linux.Kernel.IO.Uring,
            _ wakeup: borrowing Linux.Kernel.Event.Descriptor
        ) {
            let target = Linux.Kernel.IO.Uring.Target(descriptor: wakeup.descriptor)
            uring.next.entry.poll(
                target: target,
                events: Linux.Kernel.Event.Poll.Events(interest: .read),
                delivery: .multishot,
                trigger: .edge,
                data: Reserved.wakeup
            )
        }

        private static func start(
            into uring: inout Linux.Kernel.IO.Uring,
            _ deadline: UnsafeMutablePointer<Linux.Kernel.Time.Specification>
        ) {
            unsafe uring.next.entry.timeout(
                deadline: UnsafePointer(deadline),
                clock: .boottime,
                data: Reserved.deadline
            )
        }

        private static func move(
            into uring: inout Linux.Kernel.IO.Uring,
            _ deadline: UnsafeMutablePointer<Linux.Kernel.Time.Specification>
        ) {
            unsafe uring.next.entry.timeout(
                update: Reserved.deadline,
                deadline: UnsafePointer(deadline),
                data: Reserved.update
            )
            uring.next.entry.flags.insert(.cqeSkipSuccess)
        }

        private func arm(_ deadline: Clock.Continuous.Deadline) {
            let wanted: Linux.Kernel.Time.Specification
            if let instant = deadline.instant {
                wanted = Linux.Kernel.Time.Specification(instant.offset)
            } else if armed != nil {
                wanted = .never
            } else {
                return
            }
            guard armed != wanted else { return }

            unsafe deadlineTime.pointee = wanted
            if armed == nil {
                unsafe Self.start(into: &uring, deadlineTime)
            } else {
                unsafe Self.move(into: &uring, deadlineTime)
            }
            uring.advance()
            armed = wanted
        }

        private func publish() -> UInt32 {
            release()
            let flushed = uring.flush()
            unsubmitted &+= UInt32(clamping: UInt(flushed))
            let submissions = queued
            queued = 0
            return submissions
        }

        private func enter(waiting: Bool) throws(POSIX.Kernel.Completion.Error) {
            entries += 1
            do throws(Linux.Kernel.IO.Uring.Error) {
                let submitted = try uring.enter(
                    toSubmit: .init(_unchecked: Cardinal(UInt(unsubmitted))),
                    minComplete: waiting ? .init(_unchecked: Cardinal.one) : .zero,
                    flags: waiting ? .getEvents : []
                )
                unsubmitted &-= min(unsubmitted, UInt32(clamping: UInt(submitted)))
            } catch {
                if case .interrupted = error, waiting { return }
                throw POSIX.Kernel.Completion.Error(error)
            }
        }
    }

    extension UringState {

        func flush() throws(POSIX.Kernel.Completion.Error) -> POSIX.Kernel.Completion.Submission.Count {
            armWakeup()
            let submissions = publish()
            guard unsubmitted > 0 else { return .zero }
            try enter(waiting: false)
            return .init(_unchecked: Cardinal(UInt(submissions)))
        }

        func drain(
            _ visitor: (POSIX.Kernel.Completion.Event) -> Void
        ) -> POSIX.Kernel.Completion.Event.Count {
            .init(_unchecked: Cardinal(collect(visitor).delivered))
        }

        func wait(
            until deadline: Clock.Continuous.Deadline,
            _ visitor: (POSIX.Kernel.Completion.Event) -> Void
        ) throws(POSIX.Kernel.Completion.Error) -> POSIX.Kernel.Completion.Wait.End {
            while true {
                armWakeup()
                arm(deadline)
                _ = publish()
                try enter(waiting: true)
                let tally = collect(visitor)
                if !tally.end.isEmpty { return tally.end }
                if let failure = tally.failure { throw failure }
            }
        }

        private func collect(_ visitor: (POSIX.Kernel.Completion.Event) -> Void) -> Tally {
            var tally = Tally()
            _ = uring.drain(limit: cqCapacity) { cqe in
                self.take(cqe, into: &tally, visitor)
            }

            if tally.failedUpdates > 0 {
                staleFires &+= tally.failedUpdates
                armed = nil
            }
            if tally.fires > staleFires {
                staleFires = 0
                armed = nil
                tally.end.insert(.deadline)
            } else {
                staleFires &-= tally.fires
            }
            if tally.delivered > 0 {
                tally.end.insert(.completions)
            }
            return tally
        }

        private func take(
            _ cqe: Linux.Kernel.IO.Uring.Completion.Queue.Entry,
            into tally: inout Tally,
            _ visitor: (POSIX.Kernel.Completion.Event) -> Void
        ) {
            let failure = cqe.errorCode

            guard cqe.data.underlying & Reserved.floor == 0 else {
                switch cqe.data {
                case Reserved.wakeup:
                    tally.end.insert(.wakeup)
                    if !cqe.flags.contains(.more) { wakeupArmed = false }

                case Reserved.deadline:
                    if cqe.isExpired {
                        tally.fires += 1
                    } else if let failure {
                        armed = nil
                        tally.failure = .platform(failure)
                    }

                case Reserved.update:
                    if failure == .ENOENT {
                        tally.failedUpdates += 1
                    } else if let failure {
                        tally.failure = .platform(failure)
                    }

                default:
                    guard let token = links.removeValue(forKey: cqe.data.underlying) else { return }
                    guard var link = awaiting[token] else { return }
                    link.fired = cqe.isExpired
                    if let held = link.held {
                        awaiting[token] = nil
                        deliver(held, of: link, into: &tally, visitor)
                    } else {
                        awaiting[token] = link
                    }
                }
                return
            }

            let event = POSIX.Kernel.Completion.Event(
                token: cqe.data.retag(POSIX.Kernel.Completion.self),
                result: POSIX.Kernel.Completion.Event.Result(rawValue: cqe.result),
                buffer: cqe.buffer.index.map(POSIX.Kernel.Completion.Buffer.Provided.Index.init),
                flags: POSIX.Kernel.Completion.Event.Options(cqe.flags)
            )

            guard !awaiting.isEmpty, var link = awaiting[event.token] else {
                tally.delivered += 1
                visitor(event)
                return
            }
            if cqe.isCancelled, link.fired == nil {
                link.held = event
                awaiting[event.token] = link
                return
            }
            if !event.flags.contains(.more) { awaiting[event.token] = nil }
            if !cqe.isCancelled { link.fired = false }
            deliver(event, of: link, into: &tally, visitor)
        }

        private func deliver(
            _ event: POSIX.Kernel.Completion.Event,
            of link: Link,
            into tally: inout Tally,
            _ visitor: (POSIX.Kernel.Completion.Event) -> Void
        ) {
            tally.delivered += 1
            guard link.fired == true else {
                visitor(event)
                return
            }
            visitor(
                POSIX.Kernel.Completion.Event(
                    token: event.token,
                    result: event.result,
                    buffer: event.buffer,
                    flags: event.flags.union(.timeout)
                )
            )
        }

        func teardown() {

        }
    }

    extension POSIX.Kernel.Completion {

        public static func iouring(
            entries: Linux.Kernel.IO.Uring.Submission.Count = .init(_unchecked: Cardinal(256))
        ) throws(Error) -> POSIX.Kernel.Completion {
            guard entries > .zero, UInt32(exactly: UInt(bitPattern: Int(bitPattern: entries))) != nil else {
                throw .platform(.EINVAL)
            }

            var params = Linux.Kernel.IO.Uring.Params()
            let ring = try createRing(entries: max(entries, Reserved.least), params: &params)

            let eventfd: Linux.Kernel.Event.Descriptor
            do throws(Linux.Kernel.Event.Descriptor.Error) {
                eventfd = try .create(flags: .cloexec)
            } catch {
                throw Error(error)
            }

            let wakeupSource: POSIX.Kernel.Wakeup.Source
            do throws(Linux.Kernel.Event.Descriptor.Error) {
                wakeupSource = POSIX.Kernel.Wakeup.Source(descriptor: try .create(flags: .cloexec))
            } catch {
                throw Error(error)
            }
            do throws(Linux.Kernel.IO.Uring.Error) {
                try ring.register(eventfd: eventfd.descriptor)
            } catch {
                throw Error(error)
            }

            let state = UringState(
                uring: consume ring,
                cqCapacity: params.cqEntries,
                sqCapacity: UInt32(clamping: UInt(params.sqEntries)),
                wakeupSource: wakeupSource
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
                wait: { (deadline: Clock.Continuous.Deadline, visitor: (Event) -> Void) throws(Error) -> Wait.End in
                    try state.wait(until: deadline, visitor)
                },
                register: {
                    (base: Memory.Address, stride: Memory.Address.Count, count: Memory.Pool.Count) throws(Error) in
                    try state.register(base: base, stride: stride, count: count)
                },
                unregister: { [ended = state.ended] pool in ended.put(pool) },
                provide: {
                    (group: Buffer.Group, count: Memory.Pool.Count, size: Memory.Address.Count) throws(Error) -> Buffer.Supply.Ring in
                    try state.provide(group: group, count: count, size: size)
                },
                entries: { state.entries },
                close: {
                    state.teardown()
                },
                overflowCount: { .zero }

            )

            return POSIX.Kernel.Completion(
                driver: consume driver,
                wakeup: wakeupSource.channel,
                notification: Notification(descriptor: POSIX.Kernel.Descriptor(consume eventfd)),
                capabilities: Capabilities(
                    multishot: true,
                    buffers: Capabilities.Buffers(provided: true, registered: true)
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

    extension Reserved {

        static let floor: UInt64 = 1 << 63

        static let wakeup = Linux.Kernel.IO.Uring.Operation.Data(_unchecked: UInt64.max)

        static let deadline = Linux.Kernel.IO.Uring.Operation.Data(_unchecked: UInt64.max - 1)

        static let update = Linux.Kernel.IO.Uring.Operation.Data(_unchecked: UInt64.max - 2)

        static let counted = UInt64.max >> 2

        static let slots: UInt32 = 2

        static let least = Linux.Kernel.IO.Uring.Submission.Count(_unchecked: Cardinal(4))
    }

    extension Fixed {

        func pointer(at slot: UInt16) -> UnsafeMutableRawPointer {
            // SAFETY: `slot` is below the registered count, so the buffer lies inside the region of `count * stride` bytes.
            return unsafe base.advanced(by: Int(slot) * Int(stride))
        }
    }

    extension Ended {

        func put(_ pool: consuming Memory.Allocator<Memory.Heap>.Pool) {
            var incoming: Memory.Allocator<Memory.Heap>.Pool? = consume pool
            self.pool.withLock { $0 = incoming.take() }
        }

        func take() -> Memory.Allocator<Memory.Heap>.Pool? {
            pool.withLock { $0.take() }
        }

        func put(_ provision: Provision) {
            supplies.withLock { $0.append(provision) }
            isWaiting.store(true, ordering: .releasing)
        }

        func provisions() -> [Provision] {
            guard isWaiting.load(ordering: .acquiring) else { return [] }
            isWaiting.store(false, ordering: .relaxed)
            return supplies.withLock { supplies in
                let ended = supplies
                supplies = []
                return ended
            }
        }
    }

    extension Provision {

        func fill(_ count: UInt16) {
            slots.withLock { slots in
                for index in 0..<count {
                    slots.offer(index)
                }
                slots.ring.advance()
            }
        }

        func recycle(_ index: UInt16) {
            slots.withLock { slots in
                slots.offer(index)
                slots.ring.advance()
            }
        }

        func register(with uring: borrowing Linux.Kernel.IO.Uring) throws(Linux.Kernel.IO.Uring.Error) {
            // SAFETY: the kernel reads the ring only through the registration; no other task reaches it while the lock is held.
            try unsafe slots.unchecked { slots throws(Linux.Kernel.IO.Uring.Error) in
                try uring.register(slots.ring, group: group)
            }
        }
    }

    extension Slots {

        mutating func offer(_ index: UInt16) {
            let offset = Int(index) * Int(size)
            // SAFETY: `index` is below the supply's count, so the buffer lies inside the allocation of `count * size` bytes.
            unsafe ring.add(
                address: base.advanced(by: offset),
                length: Linux.Kernel.IO.Uring.Length(size),
                index: Linux.Kernel.IO.Uring.Buffer.Index(index)
            )
        }
    }

#endif
