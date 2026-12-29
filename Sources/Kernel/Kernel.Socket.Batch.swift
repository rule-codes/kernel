#if os(Linux)
    public import Linux_Kernel
    public import POSIX_Kernel_Socket

    extension Kernel.Socket {

        public typealias Batch = Linux.Kernel.Socket.Batch
    }
#endif
