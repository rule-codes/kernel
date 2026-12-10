#if !os(Windows)
    extension POSIX.Kernel.Thread.Affinity {

        public enum Failure: Sendable, Equatable {

            case ignore

            case report

            case fatal
        }
    }
#endif
