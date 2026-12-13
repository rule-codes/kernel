#if os(Windows)
    extension Windows.Kernel.Completion.Wait {

        public struct End: OptionSet, Sendable, Hashable {
            public let rawValue: UInt8

            public init(rawValue: UInt8) {
                self.rawValue = rawValue
            }
        }
    }

    extension Windows.Kernel.Completion.Wait.End {

        public static let completions = Self(rawValue: 1 << 0)

        public static let deadline = Self(rawValue: 1 << 1)

        public static let wakeup = Self(rawValue: 1 << 2)
    }
#endif
