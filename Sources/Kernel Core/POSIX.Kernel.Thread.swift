#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    extension POSIX.Kernel.Thread {

        /// A thread's identifier: on Darwin, Darwin's own.
        public typealias ID = Darwin.Kernel.Thread.ID
    }

#elseif os(Linux) || os(Android) || os(OpenBSD)

    extension POSIX.Kernel.Thread {

        /// A thread's identifier: on Linux, Linux's own.
        public typealias ID = Linux.Kernel.Thread.ID
    }

#endif
