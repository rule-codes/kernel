import Kernel_Event
import Kernel_Test_Support
import Testing

@testable import Kernel

#if !os(Windows)
    extension Kernel.Event.Wait {
        @Suite struct Test {
            @Suite struct Integration {}
        }
    }

    extension Kernel.Event.Wait.Test {
        final class Held {
            let pipe: Kernel.Pipe.Descriptors

            init() throws {
                self.pipe = try Kernel.Event.Test.pipe()
            }
        }
    }

    extension Kernel.Event.Wait.Test.Integration {
        @Test(.timeLimit(.minutes(1))) func `a readable descriptor answers ready`() throws {
            let pipe = try Kernel.Event.Test.pipe()
            let wait = try Kernel.Event.Wait()
            Kernel.Event.Test.write(pipe.write)

            let deadline = Clock.Continuous.Deadline.after(.seconds(5), from: Clock.Continuous.now)
            let outcome = try wait.wait(for: .read, on: pipe.read, until: deadline)

            guard case .ready(let interest, _) = outcome else {
                Issue.record("expected ready, got \(outcome)")
                return
            }
            #expect(interest.contains(.read))
        }

        @Test(.timeLimit(.minutes(1))) func `a descriptor that stays idle answers expired at the deadline`() throws {
            let pipe = try Kernel.Event.Test.pipe()
            let wait = try Kernel.Event.Wait()

            let start = Clock.Continuous.now
            let deadline = Clock.Continuous.Deadline.after(.milliseconds(50), from: start)
            let outcome = try wait.wait(for: .read, on: pipe.read, until: deadline)

            #expect(outcome == .expired)
            #expect(deadline.remaining(at: Clock.Continuous.now) == .zero)
        }

        @Test(.timeLimit(.minutes(1))) func `a wakeup from another thread answers woken`() async throws {
            let pipe = try Kernel.Event.Test.pipe()
            let wait = try Kernel.Event.Wait()
            let wakeup = wait.wakeup

            let waker = Task.detached {
                try await Task.sleep(for: .milliseconds(50))
                wakeup.wake()
            }

            let outcome = try wait.wait(for: .read, on: pipe.read, until: nil)
            #expect(outcome == .woken)
            try await waker.value
        }

        @Test(.timeLimit(.minutes(1))) func `a wakeup sent before the wait ends the wait at once and is used up`() throws {
            let pipe = try Kernel.Event.Test.pipe()
            let wait = try Kernel.Event.Wait()
            wait.wakeup.wake()

            let long = Clock.Continuous.Deadline.after(.seconds(5), from: Clock.Continuous.now)
            #expect(try wait.wait(for: .read, on: pipe.read, until: long) == .woken)

            let short = Clock.Continuous.Deadline.after(.milliseconds(50), from: Clock.Continuous.now)
            #expect(try wait.wait(for: .read, on: pipe.read, until: short) == .expired)
        }

        @Test(.timeLimit(.minutes(1))) func `a wakeup kept after its wait ended reaches no later descriptor`() throws {
            func ended() throws -> Kernel.Wakeup.Channel {
                let wait = try Kernel.Event.Wait()
                return wait.wakeup
            }
            let wakeup = try ended()
            let pipes = try (0..<8).map { _ in try Kernel.Event.Wait.Test.Held() }
            wakeup.wake()

            let wait = try Kernel.Event.Wait()
            for held in pipes {
                let now = Clock.Continuous.Deadline.at(Clock.Continuous.now)
                #expect(try wait.wait(for: .read, on: held.pipe.read, until: now) == .expired)
            }
        }

        @Test(.timeLimit(.minutes(1))) func `the descriptor can be waited on again after a wait`() throws {
            let pipe = try Kernel.Event.Test.pipe()
            let wait = try Kernel.Event.Wait()

            let short = Clock.Continuous.Deadline.after(.milliseconds(20), from: Clock.Continuous.now)
            #expect(try wait.wait(for: .read, on: pipe.read, until: short) == .expired)

            Kernel.Event.Test.write(pipe.write)
            let long = Clock.Continuous.Deadline.after(.seconds(5), from: Clock.Continuous.now)
            guard case .ready = try wait.wait(for: .read, on: pipe.read, until: long) else {
                Issue.record("expected ready on the second wait")
                return
            }
        }
    }
#endif
