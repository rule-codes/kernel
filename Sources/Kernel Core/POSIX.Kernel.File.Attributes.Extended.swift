#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    extension POSIX.Kernel.File.Attributes {

        /// Extended attributes: on Darwin, Darwin's own.
        public typealias Extended = Darwin.Kernel.File.Attributes.Extended
    }

#elseif os(Linux)

    extension POSIX.Kernel.File.Attributes {

        /// Extended attributes: on Linux, Linux's own.
        public typealias Extended = Linux.Kernel.File.Attributes.Extended
    }

#endif
