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

        @available(*, deprecated, renamed: "attributes")
        public var copyAttributes: Bool {
            get { attributes }
            set { attributes = newValue }
        }

        @available(*, deprecated, renamed: "init(overwrite:attributes:followSymlinks:)")
        public init(
            overwrite: Bool = false,
            copyAttributes: Bool,
            followSymlinks: Bool = true
        ) {
            self.init(overwrite: overwrite, attributes: copyAttributes, followSymlinks: followSymlinks)
        }
    }

#endif
