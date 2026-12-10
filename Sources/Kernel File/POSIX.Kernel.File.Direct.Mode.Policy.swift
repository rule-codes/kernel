#if !os(Windows)
    extension POSIX.Kernel.File.Direct.Mode {

        public enum Policy: Sendable, Equatable {

            case fallbackToBuffered

            case errorOnViolation
        }
    }
#endif
