#if !os(Windows)
    public import POSIX_Kernel_Signal

    extension POSIX.Kernel.Signal.Termination {

        public typealias Error = POSIX.Kernel.Signal.Stream.Error
    }
#endif
