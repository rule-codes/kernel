public import Kernel
import Synchronization

extension Kernel.Thread {

    public enum Test {

        public struct Timeout: Swift.Error, Sendable, Equatable {
            public init() {}
        }

        public final class Harness<State: Sendable>: Sendable {
            // SAFETY: operating system threads block on this pair, which an actor cannot do; an atomic cannot put a thread to sleep.
            private let mutex: Kernel.Thread.Mutex
            // SAFETY: operating system threads block on this pair, which an actor cannot do; an atomic cannot put a thread to sleep.
            private let condition: Kernel.Thread.Condition
            // SAFETY: a lock, because the threads that block on the pair read and write the state; an atomic cannot hold any value.
            private let state: Synchronization::Mutex<State>

            public init(_ initial: State) {
                self.mutex = Kernel.Thread.Mutex()
                self.condition = Kernel.Thread.Condition()
                self.state = Synchronization::Mutex(initial)
            }

            public func withLock<R: Sendable>(_ body: (inout State) -> R) -> R {
                mutex.lock()
                defer { mutex.unlock() }
                return state.withLock { state in body(&state) }
            }

            public func update(_ body: (inout State) -> Void) {
                mutex.lock()
                state.withLock { state in body(&state) }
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

                while !state.withLock({ state in predicate(state) }) {
                    let signaled = condition.wait(mutex: mutex, timeout: timeout)
                    if !signaled { throw Timeout() }
                }
            }
        }
    }
}
