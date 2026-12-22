#if os(Linux)

    import Error
    import Linux_Kernel
    import Testing

    @testable @_spi(Syscall) import Kernel_File

    @Suite struct `POSIX.Kernel.File.Clone.Error Tests` {
        @Test func `a failure from the system call keeps its meaning`() {
            let missing = POSIX.Kernel.File.Clone.Error(
                from: Linux.Kernel.File.Clone.Error.Syscall.platform(code: .ENOENT, operation: .ficlone)
            )
            #expect(missing == .sourceNotFound)
        }
    }

#endif
