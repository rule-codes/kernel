#if !os(Windows)
    internal import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Stream.Owner.State {

        internal struct Subscriber {
            internal let signals: Swift.Set<POSIX.Kernel.Signal.Number>
            internal var pending: [POSIX.Kernel.Signal.Number] = []
            internal var waiting: [POSIX.Kernel.Signal.Stream.Owner.Continuation] = []
        }
    }
#endif
