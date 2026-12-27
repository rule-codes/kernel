public import Kernel
import Synchronization

extension Kernel.Thread.Test {

    public final class Box<T: Sendable>: Sendable {
        // SAFETY: a lock, because operating system threads share this box, which an actor cannot serve; it holds any value, so no atomic can.
        private let value: Synchronization::Mutex<T>

        public init(_ initial: T) {
            self.value = Synchronization::Mutex(initial)
        }

        public func withLock<R: Sendable, E: Swift.Error>(_ body: (inout T) throws(E) -> R) throws(E) -> R {
            try value.withLock { value throws(E) -> R in try body(&value) }
        }
    }
}
