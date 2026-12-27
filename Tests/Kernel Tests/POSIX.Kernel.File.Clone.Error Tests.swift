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

        @Test func `each code of a clone has its own meaning`() {
            typealias Failure = POSIX.Kernel.File.Clone.Error
            let codes: [(Error::Error.Code, Failure)] = [
                (.ENOENT, .sourceNotFound), (.EEXIST, .destinationExists), (.EACCES, .permissionDenied),
                (.EPERM, .permissionDenied), (.EXDEV, .crossDevice), (.EISDIR, .isDirectory), (.ENOTSUP, .notSupported),
                (.EIO, .platform(code: .EIO, operation: .copy)),
            ]
            for (code, meaning) in codes {
                #expect(Failure(code: code, operation: .copy) == meaning)
                #expect(Failure(from: Failure.Syscall.platform(code: code, operation: .copy)) == meaning)
            }
            #expect(Failure(from: Failure.Syscall.notSupported(operation: .ficlone)) == .notSupported)
        }

        @Test func `an operation of the system call keeps its name`() {
            let operations: [(Linux.Kernel.File.Clone.Error.Operation, POSIX.Kernel.File.Clone.Error.Operation)] = [
                (.statfs, .statfs), (.stat, .stat), (.ficlone, .ficlone), (.copyFileRange, .copyFileRange),
            ]
            for (operation, named) in operations {
                let error = POSIX.Kernel.File.Clone.Error(
                    from: Linux.Kernel.File.Clone.Error.Syscall.platform(code: .EIO, operation: operation)
                )
                #expect(error == .platform(code: .EIO, operation: named))
            }
        }
    }

#endif
