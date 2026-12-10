#if !os(Windows)
    extension POSIX.Kernel.File.Direct.Error.Operation {
        public enum Sector: Swift.String, Sendable, Equatable {
            case getSize
        }
    }
#endif
