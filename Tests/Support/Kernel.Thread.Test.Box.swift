public import Kernel

@available(*, deprecated, renamed: "Kernel.Thread.Test.Box")
public typealias LockedBox<T> = Kernel.Thread.Test.Box<T>

extension Kernel.Thread.Test {

    /// A value that threads share, read and written only under its mutex.
    public final class Box<T> {
        private var value: T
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

// swift-linter:disable:next unchecked sendable without reason
// REASON: the mutex owns `value`; every read and write goes through `withLock`.
extension Kernel.Thread.Test.Box: @unchecked Sendable where T: Sendable {}
