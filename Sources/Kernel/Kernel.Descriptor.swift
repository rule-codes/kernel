#if !os(Windows)
    public import Kernel_Event

    extension POSIX.Kernel.Descriptor {
        public typealias Interest = POSIX.Kernel.Event.Interest
    }
#endif
