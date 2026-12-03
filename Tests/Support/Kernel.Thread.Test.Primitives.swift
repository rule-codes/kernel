import Kernel

public final class LockedBox<T> {
    private var value: T
    private let lock: Kernel.Thread.Mutex

    public init(_ initial: T) {
        self.value = initial
        self.lock = .init()
    }

    public func withLock<R>(_ body: (inout T) throws -> R) rethrows -> R {
        lock.lock()
        defer { lock.unlock() }
        return try body(&value)
    }
}

// swift-linter:disable:next unchecked sendable without reason
// REASON: the mutex owns `value`; every read and write goes through `withLock`.
extension LockedBox: @unchecked Sendable where T: Sendable {}
