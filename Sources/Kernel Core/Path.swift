#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux) || os(Android) || os(OpenBSD)

    extension Path {

        /// One component of a path: on POSIX, a filename as ISO 9945 defines it.
        public typealias Component = ISO.`9945`.Filename
    }

#elseif os(Windows)

    extension Path {

        /// One component of a path: on Windows, a filename as Win32 defines it.
        public typealias Component = Microsoft.Windows.`32`.Filename
    }

#endif
