#if os(Linux)

    import Error
    import Linux_Kernel
    import Testing

    @testable @_spi(Syscall) import Kernel
    @testable @_spi(Syscall) import Kernel_Event

    @Suite struct `POSIX.Kernel.Process.Descriptor.Error Tests` {
        @Test func `a failed call reports its code`() {
            let failure = POSIX.Kernel.Process.Descriptor.Error(Linux.Kernel.Process.Descriptor.Error.create(.ENOENT))
            #expect(failure == .create(.ENOENT))
        }
    }

#endif
