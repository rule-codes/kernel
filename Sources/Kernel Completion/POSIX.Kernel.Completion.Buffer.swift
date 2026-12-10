#if !os(Windows)
    public import Tagged

    extension POSIX.Kernel.Completion {

        public enum Buffer {}
    }

    extension POSIX.Kernel.Completion.Buffer {

        public typealias Group = Tagged<POSIX.Kernel.Completion.Buffer, UInt16>
    }
#endif
