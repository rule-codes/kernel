#if os(Linux)

    extension POSIX.Kernel.File {

        public typealias Rename = Linux.Kernel.File.Rename
    }

#endif
