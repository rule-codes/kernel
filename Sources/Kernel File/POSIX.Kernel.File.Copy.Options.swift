#if !os(Windows)

    extension POSIX.Kernel.File.Copy {

        public struct Options: Sendable, Equatable {

            public var overwrite: Bool

            public var attributes: Bool

            public var followSymlinks: Bool

            public init(
                overwrite: Bool = false,
                attributes: Bool = true,
                followSymlinks: Bool = true
            ) {
                self.overwrite = overwrite
                self.attributes = attributes
                self.followSymlinks = followSymlinks
            }
        }
    }

    extension POSIX.Kernel.File.Copy.Options {
    }

#endif

#if (!os(Windows))
    extension POSIX.Kernel.File.Copy.Options: Swift.Hashable {}
#endif
