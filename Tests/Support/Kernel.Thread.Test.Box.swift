public import Kernel

extension Kernel.Thread.Test {

    public final class Box<T> {
        private var value: T
        // SAFETY: operating system threads share this box, which an actor cannot serve; it holds any value, so no atomic can.
        private let lock: Kernel.Thread.Mutex

        public init(_ initial: T) {
            self.value = initial
            self.lock = .init()
        }

        public func withLock<R, E: Swift.Error>(_ body: (inout T) throws(E) -> R) throws(E) -> R {
            lock.lock()
            defer { lock.unlock() }
            return try body(&value)
        }
    }
}

// SAFETY: the mutex owns `value`; every read and write goes through `withLock`.
extension Kernel.Thread.Test.Box: @unchecked Sendable where T: Sendable {}
