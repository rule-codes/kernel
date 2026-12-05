public import Kernel

@available(*, deprecated, renamed: "Kernel.Thread.Test")
public typealias KernelThreadTest = Kernel.Thread.Test

extension Kernel.Thread {

    public enum Test {

        public struct Timeout: Swift.Error, Sendable, Equatable {
            public init() {}
        }

        public final class Harness<State> {
            private let mutex: Kernel.Thread.Mutex
            private let condition: Kernel.Thread.Condition
            private var state: State

            public init(_ initial: State) {
                self.mutex = Kernel.Thread.Mutex()
                self.condition = Kernel.Thread.Condition()
                self.state = initial
            }

            public func withLock<R>(_ body: (inout State) -> R) -> R {
                mutex.lock()
                defer { mutex.unlock() }
                return body(&state)
            }

            @available(*, deprecated, renamed: "withLock(_:)")
            public func withLocked<R>(_ body: (inout State) -> R) -> R {
                withLock(body)
            }

            public func update(_ body: (inout State) -> Void) {
                mutex.lock()
                body(&state)
                condition.broadcast()
                mutex.unlock()
            }

            public func signal() {
                mutex.lock()
                condition.broadcast()
                mutex.unlock()
            }

            public func wait(
                until predicate: (State) -> Bool,
                timeout: Swift.Duration = .seconds(5)
            ) throws(Timeout) {
                mutex.lock()
                defer { mutex.unlock() }

                if predicate(state) { return }

                while !predicate(state) {
                    let signaled = condition.wait(mutex: mutex, timeout: timeout)
                    if !signaled { throw Timeout() }
                }
            }
        }
    }
}

// swift-linter:disable:next unchecked sendable without reason
// REASON: the mutex owns `state`; every read and write holds it, and the condition waits on it.
extension Kernel.Thread.Test.Harness: @unchecked Sendable where State: Sendable {}
