#if !os(Windows)
    extension POSIX.Kernel.File.Direct.Mode {

        public enum Resolved: Sendable, Equatable {

            case direct

            case uncached

            case buffered
        }
    }
#endif
