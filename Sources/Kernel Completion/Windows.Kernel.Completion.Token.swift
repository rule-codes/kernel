#if os(Windows)
    public import Tagged

    extension Windows.Kernel.Completion {

        public typealias Token = Tagged<Windows.Kernel.Completion, UInt64>
    }

    extension Windows.Kernel.Completion.Token {

        public init(_ identifier: UInt64) {
            self = Self(_unchecked: identifier)
        }

        public static let zero = Self(_unchecked: 0)
    }
#endif
