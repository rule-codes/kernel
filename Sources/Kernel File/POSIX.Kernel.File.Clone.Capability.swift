#if !os(Windows)
    extension POSIX.Kernel.File.Clone {

        public enum Capability: Sendable, Equatable {

            case reflink

            case none
        }
    }
#endif
