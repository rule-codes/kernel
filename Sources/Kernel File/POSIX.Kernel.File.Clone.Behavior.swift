#if !os(Windows)
    extension POSIX.Kernel.File.Clone {

        public enum Behavior: Sendable, Equatable {

            case reflinkOrFail

            case reflinkOrCopy

            case copyOnly
        }
    }
#endif
