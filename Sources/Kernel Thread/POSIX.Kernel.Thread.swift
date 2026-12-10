#if !os(Windows)
    extension POSIX.Kernel.Thread {

        public typealias Count = Tagged<POSIX.Kernel.Thread, Cardinal>
    }
#endif
