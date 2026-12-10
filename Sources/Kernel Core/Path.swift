#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux) || os(Android) || os(OpenBSD)

    extension Path {

        public typealias Component = ISO.`9945`.Filename
    }

#elseif os(Windows)
    public import Microsoft_Windows_32_Kernel_File

    extension Path {

        public typealias Component = Microsoft.Windows.`32`.Filename
    }

#endif
