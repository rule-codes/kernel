#if !os(Windows)
    public import Error

    extension POSIX.Kernel.File.Clone.Error {

        public enum Syscall: Swift.Error, Sendable {

            case platform(code: Error::Error.Code, operation: Operation)

            case notSupported(operation: Operation)
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Clone.Error.Syscall: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.File.Clone.Error.Syscall: Swift.Hashable {}
#endif
