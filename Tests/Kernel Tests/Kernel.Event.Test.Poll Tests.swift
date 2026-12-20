import Kernel_Event
import Kernel_Test_Support
import Testing

@testable import Kernel

#if !os(Windows)

    extension Kernel.Event.Source.Test.Unit {

        @Test func `the poll helper polls again after a poll that gave no events`() {
            var polls = 0
            let event = POSIX.Kernel.Event(id: POSIX.Kernel.Event.ID(_unchecked: 7), interest: .read)
            let deadline = Clock.Continuous.Deadline.after(.seconds(2), from: Clock.Continuous.now)
            var events = [POSIX.Kernel.Event](repeating: .empty, count: 1)

            let count = POSIX.Kernel.Event.Test.poll(until: deadline, into: &events) { _, output -> Cardinal in
                polls += 1
                guard polls > 1 else { return 0 }
                output[0] = event
                return 1
            }

            #expect(count == 1)
            #expect(polls == 2)
            #expect(events[0] == event)
        }

        @Test func `the poll helper gives no events once the deadline passed`() {
            var polls = 0
            let deadline = Clock.Continuous.Deadline.after(.milliseconds(20), from: Clock.Continuous.now)
            var events = [POSIX.Kernel.Event](repeating: .empty, count: 1)

            let count = POSIX.Kernel.Event.Test.poll(until: deadline, into: &events) { _, _ -> Cardinal in
                polls += 1
                return 0
            }

            #expect(count == 0)
            #expect(polls >= 1)
        }
    }

#endif
