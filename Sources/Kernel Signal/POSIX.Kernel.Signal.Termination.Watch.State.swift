#if !os(Windows)
    internal import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Termination.Watch {

        internal typealias Continuation = CheckedContinuation<POSIX.Kernel.Signal.Number?, Never>

        internal struct State: ~Copyable {
            internal var installed = false
            private var next: UInt64 = 0
            private var waiters: [UInt64: Continuation] = [:]
            private var cancelled: Set<UInt64> = []
            private var pending: POSIX.Kernel.Signal.Number?
        }
    }

    extension POSIX.Kernel.Signal.Termination.Watch.State {

        internal mutating func waiter() -> UInt64 {
            next += 1
            return next
        }

        internal mutating func enqueue(
            _ waiter: UInt64,
            _ continuation: POSIX.Kernel.Signal.Termination.Watch.Continuation
        ) {
            if cancelled.remove(waiter) != nil {
                continuation.resume(returning: nil)
            } else if let signal = pending {
                pending = nil
                continuation.resume(returning: signal)
            } else {
                waiters[waiter] = continuation
            }
        }

        internal mutating func cancel(_ waiter: UInt64) {
            if let continuation = waiters.removeValue(forKey: waiter) {
                continuation.resume(returning: nil)
            } else {
                cancelled.insert(waiter)
            }
        }

        internal mutating func deliver(
            _ signal: POSIX.Kernel.Signal.Number
        ) -> [POSIX.Kernel.Signal.Termination.Watch.Continuation] {
            guard !waiters.isEmpty else {
                pending = signal
                return []
            }
            let waiting = Array(waiters.values)
            waiters.removeAll()
            return waiting
        }
    }
#endif
