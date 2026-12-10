#if !os(Windows)
    public import Tagged

    extension POSIX.Kernel.Completion.Token {

        public init(_ identifier: UInt64) {
            self = Self(_unchecked: identifier)
        }

        public static let zero = Self(_unchecked: 0)
    }
#endif
