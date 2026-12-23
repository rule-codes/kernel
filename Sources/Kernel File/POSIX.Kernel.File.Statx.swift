#if os(Linux)

    extension POSIX.Kernel.File {

        public typealias Statx = Linux.Kernel.File.Statx
    }

#endif
