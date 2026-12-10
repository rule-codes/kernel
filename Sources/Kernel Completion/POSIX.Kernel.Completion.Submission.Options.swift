#if !os(Windows)
    extension POSIX.Kernel.Completion.Submission {

        @available(*, deprecated, renamed: "Options")
        public typealias Flags = Options

        public struct Options: OptionSet, Sendable {
            public let rawValue: UInt32
            public init(rawValue: UInt32) { self.rawValue = rawValue }
        }
    }

    #if os(Linux)

        extension POSIX.Kernel.Completion.Submission.Options {

            public static let bufferSelect = Self(rawValue: 1 << 0)

            public static let linked = Self(rawValue: 1 << 1)

            public static let drain = Self(rawValue: 1 << 2)

            public static let fixedFile = Self(rawValue: 1 << 3)
        }

    #endif
#endif
