#if !os(Windows)
    public import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Stream: AsyncSequence {

        public typealias Element = POSIX.Kernel.Signal.Number

        public func makeAsyncIterator() -> Iterator {
            Iterator(subscription: subscription)
        }
    }
#endif
