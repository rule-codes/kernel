#if !os(Windows)
    extension POSIX.Kernel.Thread {

        public typealias Count = Tagged<POSIX.Kernel.Thread, Cardinal>
    }
#endif

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    extension POSIX.Kernel.Thread {

        public typealias ID = Darwin.Kernel.Thread.ID
    }

#elseif os(Linux) || os(Android) || os(OpenBSD)

    extension POSIX.Kernel.Thread {

        public typealias ID = Linux.Kernel.Thread.ID
    }

#endif
