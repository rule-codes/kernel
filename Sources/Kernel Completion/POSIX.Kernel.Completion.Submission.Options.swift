#if !os(Windows)
    extension POSIX.Kernel.Completion.Submission {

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

            public static let multishot = Self(rawValue: 1 << 4)

            public static let pinned = Self(rawValue: 1 << 5)
        }

    #endif
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Submission.Options: Swift.Hashable {}
#endif
