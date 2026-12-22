#if !os(Windows)
    public import Memory

    extension POSIX.Kernel.File {
        public enum Direct {}
    }

    extension POSIX.Kernel.File.Direct.Requirements {

        public init(
            buffer: Memory.Alignment,
            offset: Memory.Alignment,
            length: Memory.Alignment
        ) {
            self = .known(Alignment(buffer: buffer, offset: offset, length: length))
        }

        public init(uniformAlignment alignment: Memory.Alignment) {
            self = .known(Alignment(uniform: alignment))
        }
    }
#endif
