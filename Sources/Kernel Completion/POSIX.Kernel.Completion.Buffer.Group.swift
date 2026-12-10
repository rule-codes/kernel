#if !os(Windows)
    public import Tagged

    extension POSIX.Kernel.Completion.Buffer.Group {

        public init(_ id: UInt16) {
            self = Self(_unchecked: id)
        }

        public static let none = Self(_unchecked: 0)
    }
#endif
