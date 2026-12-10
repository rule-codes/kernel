#if !os(Windows)
    extension POSIX.Kernel.Thread.Handle {

        public enum Join: Sendable {

            case checked
        }
    }
#endif
