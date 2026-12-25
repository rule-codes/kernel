#if !os(Windows)
    extension POSIX.Kernel.Event {

        public enum Trigger: Sendable, Hashable {

            case oneShot

            case edge

            case level
        }
    }
#endif
