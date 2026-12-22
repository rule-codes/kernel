#if os(Linux)

    import Error
    import Linux_Kernel
    import Testing

    @testable @_spi(Syscall) import Kernel_File

    @Suite struct `POSIX.Kernel.File.Direct.Error Tests` {
        @Test func `codes of a direct transfer keep their meaning`() {
            #expect(POSIX.Kernel.File.Direct.Error(code: .EBADF, operation: .read) == .invalidHandle)
            #expect(POSIX.Kernel.File.Direct.Error(code: .ENOTSUP, operation: .read) == .notSupported)
            #expect(POSIX.Kernel.File.Direct.Error(code: .EIO, operation: .read) == .platform(code: .EIO, operation: .read))
        }
    }

#endif
