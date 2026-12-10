#if !os(Windows)
    public import Memory
    public import Path

    extension POSIX.Kernel.File {
        public enum Direct {}
    }

    extension POSIX.Kernel.File.Direct {

        public static func requirements(
            for path: borrowing Path
        ) -> Requirements {
            .platformDefault
        }
    }

    extension POSIX.Kernel.File.Direct.Requirements {

        public init(
            buffer: Memory.Alignment,
            offset: Memory.Alignment,
            length: Memory.Alignment
        ) {
            self = .known(Alignment(buffer: buffer, offset: offset, length: length))
        }

        @available(*, deprecated, renamed: "init(buffer:offset:length:)")
        public init(
            bufferAlignment: Memory.Alignment,
            offsetAlignment: Memory.Alignment,
            lengthMultiple: Memory.Alignment
        ) {
            self.init(buffer: bufferAlignment, offset: offsetAlignment, length: lengthMultiple)
        }

        public init(uniformAlignment alignment: Memory.Alignment) {
            self = .known(Alignment(uniform: alignment))
        }
    }
#endif
