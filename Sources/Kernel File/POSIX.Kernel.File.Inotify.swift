#if os(Linux)

    extension POSIX.Kernel.File {

        public typealias Inotify = Linux.Kernel.Inotify
    }

#endif
