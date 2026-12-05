#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    internal import Darwin_Kernel

    extension POSIX.Kernel.File.Clone.Error {

        internal init(from syscall: Darwin.Kernel.File.Clone.Error.Syscall) {
            switch syscall {
            case .notSupported:
                self = .notSupported

            case .platform(let code, let operation):
                self.init(code: code, operation: .init(operation))
            }
        }
    }

#endif
