#if !os(Windows)
    extension POSIX.Kernel.Completion.Capabilities {

        public struct Buffers: Sendable {

            public let provided: Bool

            public let registered: Bool

            public init(
                provided: Bool = false,
                registered: Bool = false
            ) {
                self.provided = provided
                self.registered = registered
            }
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Capabilities.Buffers: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Completion.Capabilities.Buffers: Swift.Hashable {}
#endif
