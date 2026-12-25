#if !os(Windows)
    public import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Stream {

        public struct Iterator: Sendable {

            internal let subscription: Subscription
        }
    }

    extension POSIX.Kernel.Signal.Stream.Iterator: AsyncIteratorProtocol {

        public mutating func next() async -> POSIX.Kernel.Signal.Number? {
            await POSIX.Kernel.Signal.Stream.Owner.next(subscription.identifier)
        }
    }
#endif
