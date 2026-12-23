#if !os(Windows)
    internal import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Stream.Owner {

        internal typealias Continuation = CheckedContinuation<POSIX.Kernel.Signal.Number?, Never>
    }
#endif
