#if !os(Windows)

    import Kernel_Event
    import Testing

    @testable import Kernel

    @Suite struct `POSIX.Kernel.Event.Driver.Timer Tests` {
        @Test func `every operation is refused`() {
            let timer = POSIX.Kernel.Event.Driver.Timer.unsupported
            let id = POSIX.Kernel.Event.ID(_unchecked: 1)
            #expect(throws: POSIX.Kernel.Event.Driver.Error.unsupportedPlatform) { try timer.add(id) }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.unsupportedPlatform) {
                try timer.arm(id, Clock.Continuous.Instant(offset: .zero))
            }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.unsupportedPlatform) { try timer.disarm(id) }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.unsupportedPlatform) { try timer.remove(id) }
        }
    }

#endif
