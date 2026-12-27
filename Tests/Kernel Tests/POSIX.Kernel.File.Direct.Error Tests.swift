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

        @Test func `a failure from the system call keeps its meaning`() {
            typealias Failure = POSIX.Kernel.File.Direct.Error
            #expect(Failure(from: .invalidDescriptor(operation: .open)) == .invalidHandle)
            #expect(Failure(from: .notSupported(operation: .open)) == .notSupported)
            #expect(Failure(from: .alignmentViolation(operation: .write)) == .platform(code: .EINVAL, operation: .write))
            #expect(Failure(from: .platform(code: .EBADF, operation: .open)) == .invalidHandle)
        }
    }

#endif
