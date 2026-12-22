#if os(Linux)

    import Linux_Kernel
    import Testing

    @testable @_spi(Syscall) import Kernel
    @testable @_spi(Syscall) import Kernel_Event

    @Suite struct `Linux.Kernel.Time.Specification Tests` {
        @Test func `an instant that is not after zero still arms a timer`() {
            let now = Linux.Kernel.Time.Specification(Clock.Continuous.Instant(offset: .zero))
            #expect(now == Linux.Kernel.Time.Specification(seconds: 0, nanoseconds: 1))
        }
    }

#endif
