#if os(Linux)

    import Linux_Kernel
    import Testing

    @testable @_spi(Syscall) import Kernel_Completion

    @Suite(.enabled(if: Linux.Kernel.IO.Uring.isSupported)) struct `POSIX.Kernel.Completion Tests` {
        @Test func `the platform's queue has not overflowed when new`() throws {
            let completion = try POSIX.Kernel.Completion.platform()
            #expect(completion.overflowCount == .zero)
            completion.close()
        }
    }

#endif
