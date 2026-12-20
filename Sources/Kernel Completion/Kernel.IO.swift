#if os(Linux)

    public import Linux_Kernel
    public import POSIX_Kernel_File

    extension Kernel.IO {

        public typealias Uring = Linux.Kernel.IO.Uring
    }

#endif
