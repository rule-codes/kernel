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

    extension POSIX.Kernel.File.Open.Configuration {

        func options(for resolved: POSIX.Kernel.File.Direct.Mode.Resolved) -> POSIX.Kernel.File.Open.Options {
            var options: POSIX.Kernel.File.Open.Options = []
            if create { options.insert(.create) }
            if truncate { options.insert(.truncate) }
            #if os(Linux)
                if resolved == .direct { options.insert(.direct) }
            #elseif os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
                if resolved == .direct { options.insert(.noCache) }
            #endif
            return options
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Open.Configuration: Swift.Hashable {}
#endif
