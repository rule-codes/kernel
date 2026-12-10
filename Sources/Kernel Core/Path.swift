#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux) || os(Android) || os(OpenBSD)

    extension Path {

        public typealias Component = ISO.`9945`.Filename
    }

#elseif os(Windows)
    extension Path {

        public typealias Component = Microsoft.Windows.`32`.Filename
    }

#endif
