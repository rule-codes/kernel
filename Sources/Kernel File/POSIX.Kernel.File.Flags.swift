#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    extension POSIX.Kernel.File {

        public typealias Flags = Darwin.Kernel.File.Flags
    }

#endif
