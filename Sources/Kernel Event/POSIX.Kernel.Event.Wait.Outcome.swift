#if !os(Windows)
    extension POSIX.Kernel.Event.Wait {

        public enum Outcome: Sendable, Equatable {

            case ready(POSIX.Kernel.Event.Interest, POSIX.Kernel.Event.Options)

            case woken

            case expired
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Event.Wait.Outcome: Swift.Hashable {}
#endif
