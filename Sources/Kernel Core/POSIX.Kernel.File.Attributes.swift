#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    extension POSIX.Kernel.File.Attributes {

        public typealias Extended = Darwin.Kernel.File.Attributes.Extended
    }

#elseif os(Linux)

    extension POSIX.Kernel.File.Attributes {

        public typealias Extended = Linux.Kernel.File.Attributes.Extended
    }

#endif
