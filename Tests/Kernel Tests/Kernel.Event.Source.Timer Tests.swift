import Kernel_Test_Support
import Testing

@testable import Kernel

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    extension POSIX.Kernel.Event.Source.Test {
        @Suite(
            .disabled(
                if: Toolchain.hasTaggedMetadataSIGSEGV,

            )
        )
        struct Timer {}
    }

    extension POSIX.Kernel.Event.Source.Test.Timer {

        static func instant(after duration: Duration) -> Clock.Continuous.Instant {
            Clock.Continuous.Instant(offset: Clock.Continuous.now.offset + duration)
        }

        static func next(
            _ source: borrowing POSIX.Kernel.Event.Source,
            before deadline: Clock.Continuous.Instant
        ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event? {
            var events = [POSIX.Kernel.Event](repeating: .empty, count: 4)
            while Clock.Continuous.now < deadline {
                let count = try source.poll(deadline: .at(deadline), into: &events)
                if count > 0 { return events[0] }
            }
            return nil
        }

        @Test func `a timer fires at its instant on the continuous clock`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let id = try source.timer()
            let instant = Self.instant(after: .milliseconds(50))
            try source.arm(id: id, at: instant)

            let event = try Self.next(source, before: Self.instant(after: .seconds(5)))

            #expect(event?.id == id)
            #expect(event?.interest == .timer)
            #expect(Clock.Continuous.now >= instant)
            source.close()
        }

        @Test func `a timer fires once for each arm`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let id = try source.timer()
            try source.arm(id: id, at: Self.instant(after: .milliseconds(10)))
            #expect(try Self.next(source, before: Self.instant(after: .seconds(5)))?.id == id)
            #expect(try Self.next(source, before: Self.instant(after: .milliseconds(100))) == nil)

            try source.arm(id: id, at: Self.instant(after: .milliseconds(10)))
            #expect(try Self.next(source, before: Self.instant(after: .seconds(5)))?.id == id)
            source.close()
        }

        @Test func `an armed timer moves to its new instant`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let id = try source.timer()
            try source.arm(id: id, at: Self.instant(after: .milliseconds(50)))
            let moved = Self.instant(after: .milliseconds(400))
            try source.arm(id: id, at: moved)

            #expect(try Self.next(source, before: Self.instant(after: .milliseconds(200))) == nil)
            let event = try Self.next(source, before: Self.instant(after: .seconds(5)))

            #expect(event?.id == id)
            #expect(Clock.Continuous.now >= moved)
            source.close()
        }

        @Test func `a timer moved earlier fires at its new instant`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let id = try source.timer()
            try source.arm(id: id, at: Self.instant(after: .seconds(60)))
            try source.arm(id: id, at: Self.instant(after: .milliseconds(20)))

            #expect(try Self.next(source, before: Self.instant(after: .seconds(5)))?.id == id)
            source.close()
        }

        @Test func `a removed timer does not fire`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let id = try source.timer()
            try source.arm(id: id, at: Self.instant(after: .milliseconds(20)))
            try source.deregister(id: id)

            #expect(try Self.next(source, before: Self.instant(after: .milliseconds(200))) == nil)
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) {
                try source.arm(id: id, at: Self.instant(after: .milliseconds(20)))
            }
            source.close()
        }

        @Test func `a disarmed timer does not fire until it is armed again`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let id = try source.timer()
            try source.arm(id: id, at: Self.instant(after: .milliseconds(20)))
            try source.disarm(id: id)

            #expect(try Self.next(source, before: Self.instant(after: .milliseconds(200))) == nil)

            try source.arm(id: id, at: Self.instant(after: .milliseconds(20)))
            #expect(try Self.next(source, before: Self.instant(after: .seconds(5)))?.id == id)
            source.close()
        }

        @Test func `an instant that has passed fires at the next poll`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let id = try source.timer()
            try source.arm(id: id, at: Clock.Continuous.Instant(offset: Clock.Continuous.now.offset - .seconds(1)))

            #expect(try Self.next(source, before: Self.instant(after: .seconds(5)))?.id == id)
            source.close()
        }

        @Test func `two timers fire in the order of their instants`() throws {
            let source = try POSIX.Kernel.Event.Source.platform()
            let late = try source.timer()
            let early = try source.timer()
            try source.arm(id: late, at: Self.instant(after: .milliseconds(300)))
            try source.arm(id: early, at: Self.instant(after: .milliseconds(30)))

            #expect(try Self.next(source, before: Self.instant(after: .seconds(5)))?.id == early)
            #expect(try Self.next(source, before: Self.instant(after: .seconds(5)))?.id == late)
            source.close()
        }
    }

#endif

#if !os(Windows)

    extension POSIX.Kernel.Event.Driver.Test.Unit {

        @Test
        func `a driver without timers refuses a timer`() throws {
            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, _ in },
                poll: { _, _ in 0 },
                close: {}
            )
            #expect(throws: POSIX.Kernel.Event.Driver.Error.unsupportedPlatform) {
                try driver._timer()
            }
            driver._close()
        }

        @Test
        func `a timer's event is reported with the interest timer`() throws {
            var armed: [Clock.Continuous.Instant] = []
            var removed: [POSIX.Kernel.Event.ID] = []
            var timerID = POSIX.Kernel.Event.ID(_unchecked: 0)

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, _ in },
                poll: { _, output in
                    output[0] = POSIX.Kernel.Event(id: timerID, interest: .read)
                    return 1
                },
                close: {},
                timer: POSIX.Kernel.Event.Driver.Timer(
                    add: { _ in },
                    arm: { _, instant in armed.append(instant) },
                    disarm: { _ in },
                    remove: { id in removed.append(id) }
                )
            )

            timerID = try driver._timer()
            let instant = Clock.Continuous.Instant(offset: .seconds(1))
            try driver._schedule(timerID, instant)
            #expect(armed == [instant])

            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 1)
            #expect(try driver._poll(nil, &buffer) == 1)
            #expect(buffer[0] == POSIX.Kernel.Event(id: timerID, interest: .timer))

            try driver._deregister(timerID)
            #expect(removed == [timerID])
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) {
                try driver._schedule(timerID, instant)
            }
            driver._close()
        }
    }

#endif
