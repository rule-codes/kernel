#if !os(Windows)
    extension POSIX.Kernel.File.Direct.Error.Operation {
        public enum Cache: Swift.String, Sendable, Equatable {
            case set
            case clear
        }
    }
#endif
