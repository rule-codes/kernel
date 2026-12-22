#if !os(Windows)
    extension POSIX.Kernel.File.Direct.Error {

        public enum Operation: Sendable, Equatable {
            case open
            case cache(Cache)
            case sector(Sector)
            case read
            case write
        }
    }

    extension POSIX.Kernel.File.Direct.Error.Operation {
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Direct.Error.Operation: Swift.Hashable {}
#endif
