#if !os(Windows)
    extension Kernel.Descriptor {
        public typealias Interest = Kernel.Event.Interest
    }
#endif
