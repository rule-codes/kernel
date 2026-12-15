#if !os(Windows)
    extension POSIX.Kernel.Completion.Event {

        public struct Options: OptionSet, Sendable, Hashable {
            public let rawValue: UInt32

            public init(rawValue: UInt32) {
                self.rawValue = rawValue
            }
        }
    }

    extension POSIX.Kernel.Completion.Event.Options {

        public static let more = Self(rawValue: 1 << 0)

        public static let timeout = Self(rawValue: 1 << 1)

        public static let notice = Self(rawValue: 1 << 2)
    }
#endif
