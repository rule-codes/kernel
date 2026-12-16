#if !os(Windows)
    public import POSIX_Kernel_Signal
    internal import Synchronization

    extension POSIX.Kernel.Signal {

        public enum Termination {}
    }

    extension POSIX.Kernel.Signal.Termination {

        public static let signals: [POSIX.Kernel.Signal.Number] = [.terminate, .interrupt]

        public static func wait() async throws(Error) -> POSIX.Kernel.Signal.Number? {
            try Watch.install()
            let waiter = Watch.state.withLock { $0.waiter() }
            return await withTaskCancellationHandler {
                await withCheckedContinuation { continuation in
                    Watch.state.withLock { $0.enqueue(waiter, continuation) }
                }
            } onCancel: {
                Watch.state.withLock { $0.cancel(waiter) }
            }
        }
    }
#endif
