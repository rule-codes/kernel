#if !os(Windows)
    internal import POSIX_Kernel_Signal
    internal import POSIX_Kernel_File
    internal import POSIX_Kernel_Thread
    internal import Synchronization

    extension POSIX.Kernel.Signal.Termination {

        internal enum Watch {}
    }

    extension POSIX.Kernel.Signal.Termination.Watch {

        internal static let channel: Result<POSIX.Kernel.Pipe.Descriptors, POSIX.Kernel.Pipe.Error> = {
            do throws(POSIX.Kernel.Pipe.Error) {
                return .success(try POSIX.Kernel.Pipe.pipe())
            } catch {
                return .failure(error)
            }
        }()

        // swift-linter:disable:next lock without reason
        // REASON: the watching thread is a kernel thread, not a task; it resumes the waiters it takes out under this lock.
        internal static let state = Mutex(State())
    }

    extension POSIX.Kernel.Signal.Termination.Watch {

        internal static func install() throws(POSIX.Kernel.Signal.Termination.Error) {
            try state.withLock { (state: inout State) throws(POSIX.Kernel.Signal.Termination.Error) in
                guard !state.installed else { return }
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
                for signal in POSIX.Kernel.Signal.Termination.signals {
                    do throws(POSIX.Kernel.Signal.Error) {
                        try unsafe POSIX.Kernel.Signal.Action.set(
                            signal: signal,
                            unsafe POSIX.Kernel.Signal.Action.Configuration(
                                handler: .custom(handler),
                                flags: .restart
                            )
                        )
                    } catch {
                        throw .action(error)
                    }
                }
                state.installed = true
            }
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
