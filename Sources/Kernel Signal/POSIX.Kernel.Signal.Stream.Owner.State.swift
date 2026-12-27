#if !os(Windows)
    internal import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Stream.Owner {

        internal struct State: ~Copyable {
            internal var started = false
            internal var former: [POSIX.Kernel.Signal.Number: POSIX.Kernel.Signal.Action.Configuration] = [:]
            private var last: UInt64 = 0
            private var subscribers: [UInt64: Subscriber] = [:]
        }
    }

    extension POSIX.Kernel.Signal.Stream.Owner.State {

        internal mutating func subscribe(_ signals: Swift.Set<POSIX.Kernel.Signal.Number>) -> UInt64 {
            last += 1
            subscribers[last] = .init(signals: signals)
            return last
        }

        internal mutating func unsubscribe(
            _ identifier: UInt64
        ) -> [POSIX.Kernel.Signal.Stream.Owner.Continuation] {
            subscribers.removeValue(forKey: identifier)?.waiting ?? []
        }

        internal mutating func release() -> [POSIX.Kernel.Signal.Number: POSIX.Kernel.Signal.Action.Configuration] {
            let wanted = subscribers.values.reduce(into: Swift.Set<POSIX.Kernel.Signal.Number>()) { $0.formUnion($1.signals) }
            let released = former.filter { !wanted.contains($0.key) }
            former = former.filter { wanted.contains($0.key) }
            return released
        }

        internal mutating func enqueue(
            _ identifier: UInt64,
            _ continuation: POSIX.Kernel.Signal.Stream.Owner.Continuation
        ) {
            guard var subscriber = subscribers[identifier] else {
                continuation.resume(returning: nil)
                return
            }
            if subscriber.pending.isEmpty {
                subscriber.waiting.append(continuation)
            } else {
                continuation.resume(returning: subscriber.pending.removeFirst())
            }
            subscribers[identifier] = subscriber
        }

        internal mutating func deliver(
            _ signal: POSIX.Kernel.Signal.Number
        ) -> [POSIX.Kernel.Signal.Stream.Owner.Continuation] {
            var resumed: [POSIX.Kernel.Signal.Stream.Owner.Continuation] = []
            for (identifier, var subscriber) in subscribers where subscriber.signals.contains(signal) {
                if !subscriber.waiting.isEmpty {
                    resumed.append(subscriber.waiting.removeFirst())
                } else if !subscriber.pending.contains(signal) {
                    subscriber.pending.append(signal)
                }
                subscribers[identifier] = subscriber
            }
            return resumed
        }
    }
#endif
