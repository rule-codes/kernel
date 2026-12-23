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
                try start(&state)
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
            for signal in state.unwanted() {
                guard let former = state.former.removeValue(forKey: signal) else { continue }
                do throws(POSIX.Kernel.Signal.Error) {
                    try unsafe POSIX.Kernel.Signal.Action.set(signal: signal, former)
                } catch {
                    preconditionFailure("A signal that took a handler refused its former one: \(error)")
                }
            }
        }

        private static func start(_ state: inout State) throws(POSIX.Kernel.Signal.Stream.Error) {
            guard !state.started else { return }
            switch channel {
            case .failure(let error):
                throw .pipe(error)

            case .success:
                break
            }
            do throws(POSIX.Kernel.Thread.Error) {
                try POSIX.Kernel.Thread.create { read() }.detach()
            } catch {
                throw .thread(error)
            }
            state.started = true
        }

        internal static let handler: @convention(c) (Int32) -> Void = { number in
            switch channel {
            case .success(let pipe):
                var byte = UInt8(truncatingIfNeeded: number)
                withUnsafeBytes(of: &byte) { buffer in
                    do throws(POSIX.Kernel.IO.Write.Error) {
                        _ = try unsafe POSIX.Kernel.IO.Write.write(pipe.write, from: buffer)
                    } catch {
                    }
                }

            case .failure:
                break
            }
        }

        internal static func read() {
            switch channel {
            case .success(let pipe):
                var byte: UInt8 = 0
                while true {
                    let count = withUnsafeMutableBytes(of: &byte) { buffer -> Cardinal in
                        do throws(POSIX.Kernel.IO.Read.Error) {
                            return try unsafe POSIX.Kernel.IO.Read.read(pipe.read, into: buffer)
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

            case .failure:
                return
            }
        }
    }
#endif
