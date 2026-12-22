#if !os(Windows)
    extension POSIX.Kernel.Completion {

        public struct Capabilities: Sendable {

            public let multishot: Bool

            public let buffers: Buffers

            public init(
                multishot: Bool = false,
                buffers: Buffers = .init()
            ) {
                self.multishot = multishot
                self.buffers = buffers
            }
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Capabilities: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Completion.Capabilities: Swift.Hashable {}
#endif
