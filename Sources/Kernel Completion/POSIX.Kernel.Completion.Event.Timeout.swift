#if !os(Windows)
    extension POSIX.Kernel.Completion.Event {

        public struct Timeout: Swift.Error, Equatable, Hashable {
            public init() {}
        }
    }

    extension POSIX.Kernel.Completion.Event {

        public var timeout: Timeout? {
            flags.contains(.timeout) ? Timeout() : nil
        }
    }
#endif
