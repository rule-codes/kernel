#if !os(Windows)
    public import Kernel_Event

    extension Kernel.Descriptor {
        public typealias Interest = Kernel.Event.Interest
    }
#endif
