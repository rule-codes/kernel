#if !os(Windows)
    extension POSIX.Kernel.Completion {

        public struct Capabilities: Sendable {

            public let multishot: Bool

            public let providedBuffers: Bool

            public let registeredBuffers: Bool

            public init(
                multishot: Bool = false,
                providedBuffers: Bool = false,
                registeredBuffers: Bool = false
            ) {
                self.multishot = multishot
                self.providedBuffers = providedBuffers
                self.registeredBuffers = registeredBuffers
            }
        }
    }
#endif
