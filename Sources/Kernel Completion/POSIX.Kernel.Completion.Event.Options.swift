#if !os(Windows)
    extension POSIX.Kernel.Completion.Event {

        @available(*, deprecated, renamed: "Options")
        public typealias Flags = Options

        public struct Options: OptionSet, Sendable, Hashable {
            public let rawValue: UInt32

            public init(rawValue: UInt32) {
                self.rawValue = rawValue
            }
        }
    }

    extension POSIX.Kernel.Completion.Event.Options {

        public static let more = Self(rawValue: 1 << 0)
    }
#endif
