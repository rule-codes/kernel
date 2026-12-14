#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    public import POSIX_Kernel_Socket

    extension POSIX.Kernel.Socket {

        public typealias Descriptor = POSIX.Kernel.Socket.Descriptor
    }
#elseif os(Windows)
    public import Windows_Kernel_Socket

    extension Windows.Kernel.Socket {

        public typealias Descriptor = Windows.Kernel.Socket.Descriptor
    }
#endif
