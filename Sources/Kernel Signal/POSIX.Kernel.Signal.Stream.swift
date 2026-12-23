#if !os(Windows)
    public import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal {

        public struct Stream: Sendable {

            internal let subscription: Subscription

            public init<Signals: Swift.Sequence<POSIX.Kernel.Signal.Number>>(
                _ signals: Signals
            ) throws(Error) {
                self.subscription = Subscription(identifier: try Owner.begin(signals))
            }
        }
    }
#endif
