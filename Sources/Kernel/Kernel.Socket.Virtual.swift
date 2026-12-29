#if os(Linux)
    public import Linux_Kernel
    public import POSIX_Kernel_Socket

    extension Kernel.Socket {

        public typealias Virtual = Linux.Kernel.Socket.Virtual
    }
#elseif os(macOS)
    public import Darwin_Kernel
    public import POSIX_Kernel_Socket

    extension Kernel.Socket {

        public typealias Virtual = Apple.Darwin.Kernel.Socket.Virtual
    }
#endif
