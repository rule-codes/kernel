#if !os(Windows)
    public import Error

    extension POSIX.Kernel.File.Direct.Error {

        public enum Syscall: Swift.Error, Sendable, Equatable {

            case platform(code: Error::Error.Code, operation: Operation)

            case invalidDescriptor(operation: Operation)

            case alignmentViolation(operation: Operation)

            case notSupported(operation: Operation)
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Direct.Error.Syscall: Swift.Hashable {}
#endif
