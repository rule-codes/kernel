#if os(Windows)

    extension Windows.Kernel.File.Copy {

        // UNFROZEN: copy options gain fields as more copy behaviours are exposed.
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

#endif
