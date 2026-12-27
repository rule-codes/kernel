#if !os(Windows)
    internal import POSIX_Kernel_Signal
    internal import POSIX_Kernel_File
    internal import POSIX_Kernel_Thread
    internal import Synchronization

    extension POSIX.Kernel.Signal.Stream {

        internal enum Owner {}
    }

    extension POSIX.Kernel.Signal.Stream.Owner {

        internal static let channel: Result<POSIX.Kernel.Pipe.Descriptors, POSIX.Kernel.Pipe.Error> = {
            do throws(POSIX.Kernel.Pipe.Error) {
                return .success(try POSIX.Kernel.Pipe.pipe())
            } catch {
                return .failure(error)
            }
        }()

        // SAFETY: the watching thread is a kernel thread, not a task; it resumes the waiters it takes out under this lock.
        internal static let state = Mutex(State())
    }

    extension POSIX.Kernel.Signal.Stream.Owner {

        internal static func begin<Signals: Swift.Sequence<POSIX.Kernel.Signal.Number>>(
            _ signals: Signals
        ) throws(POSIX.Kernel.Signal.Stream.Error) -> UInt64 {
            let wanted = Swift.Set(signals)
            for signal in wanted where signal == .kill || signal == .stop {
                throw .uncatchable(signal)
            }
            return try state.withLock { (state: inout State) throws(POSIX.Kernel.Signal.Stream.Error) in
                try start(&state) { () throws(POSIX.Kernel.Thread.Error) in
                    try POSIX.Kernel.Thread.create { open(channel) { read($0.read) } }.detach()
                }
                for signal in wanted where state.former[signal] == nil {
                    do throws(POSIX.Kernel.Signal.Error) {
                        state.former[signal] = try unsafe POSIX.Kernel.Signal.Action.set(
                            signal: signal,
                            unsafe POSIX.Kernel.Signal.Action.Configuration(
                                handler: .custom(handler),
                                flags: .restart
                            )
                        )
                    } catch {
                        restore(&state)
                        throw .action(error)
                    }
                }
                return state.subscribe(wanted)
            }
        }

        internal static func next(_ identifier: UInt64) async -> POSIX.Kernel.Signal.Number? {
            await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    state.withLock { $0.enqueue(identifier, continuation) }
                }
            } onCancel: {
                end(identifier)
            }
        }

        internal static func end(_ identifier: UInt64) {
            let waiting = state.withLock { (state: inout State) in
                let waiting = state.unsubscribe(identifier)
                restore(&state)
                return waiting
            }
            for continuation in waiting {
                continuation.resume(returning: nil)
            }
        }

        private static func restore(_ state: inout State) {
            for (signal, former) in state.release() {
                do throws(POSIX.Kernel.Signal.Error) {
                    try unsafe POSIX.Kernel.Signal.Action.set(signal: signal, former)
                } catch {
                    state.former[signal] = former
                }
            }
        }

        internal static func start(
            _ state: inout State,
            by watching: () throws(POSIX.Kernel.Thread.Error) -> Void
        ) throws(POSIX.Kernel.Signal.Stream.Error) {
            guard !state.started else { return }
            switch channel {
            case .success: break
            case .failure(let error): throw .pipe(error)
            }
            do throws(POSIX.Kernel.Thread.Error) {
                try watching()
            } catch {
                throw .thread(error)
            }
            state.started = true
        }

        internal static let handler: @convention(c) (Int32) -> Void = { number in
            open(channel) { send(number, to: $0.write) }
        }

        internal static func open(
            _ channel: borrowing Result<POSIX.Kernel.Pipe.Descriptors, POSIX.Kernel.Pipe.Error>,
            _ body: (borrowing POSIX.Kernel.Pipe.Descriptors) -> Void
        ) {
            switch channel {
            case .success(let pipe): body(pipe)
            case .failure: break
            }
        }

        internal static func send(_ number: Int32, to descriptor: borrowing ISO.`9945`.Kernel.Descriptor) {
            var byte = UInt8(truncatingIfNeeded: number)
            withUnsafeBytes(of: &byte) { buffer in
                do throws(POSIX.Kernel.IO.Write.Error) {
                    _ = try unsafe POSIX.Kernel.IO.Write.write(descriptor, from: buffer)
                } catch {
                }
            }
        }

        internal static func read(_ descriptor: borrowing ISO.`9945`.Kernel.Descriptor) {
            var byte: UInt8 = 0
            while true {
                let count = withUnsafeMutableBytes(of: &byte) { buffer -> Cardinal in
                    do throws(POSIX.Kernel.IO.Read.Error) {
                        return try unsafe POSIX.Kernel.IO.Read.read(descriptor, into: buffer)
                    } catch {
                        return .zero
                    }
                }
                guard count != .zero else { return }
                let signal = POSIX.Kernel.Signal.Number(rawValue: Int32(byte))
                let waiting = state.withLock { $0.deliver(signal) }
                for continuation in waiting {
                    continuation.resume(returning: signal)
                }
            }
        }
    }
#endif
