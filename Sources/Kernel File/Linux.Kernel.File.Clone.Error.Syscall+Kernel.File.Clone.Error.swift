#if os(Linux)

    internal import Linux_Kernel_File

    extension POSIX.Kernel.File.Clone.Error {

        internal init(from syscall: Linux.Kernel.File.Clone.Error.Syscall) {
            switch syscall {
            case .platform(let code, let operation):
                self.init(code: code, operation: .init(operation))
            }
        }
    }

#endif
