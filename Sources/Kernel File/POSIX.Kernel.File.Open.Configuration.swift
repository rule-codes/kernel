#if !os(Windows)
    extension POSIX.Kernel.File.Open {

        public struct Configuration: Sendable, Equatable {

            public var mode: POSIX.Kernel.File.Open.Mode

            public var create: Bool

            public var truncate: Bool

            public var cache: POSIX.Kernel.File.Direct.Mode

            public init() {
                self.mode = .read
                self.create = false
                self.truncate = false
                self.cache = .buffered
            }

            public init(mode: POSIX.Kernel.File.Open.Mode) {
                self.mode = mode
                self.create = false
                self.truncate = false
                self.cache = .buffered
            }
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Open.Configuration: Swift.Hashable {}
#endif
