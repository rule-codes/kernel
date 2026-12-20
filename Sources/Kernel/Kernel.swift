#if os(Windows)

    public import Windows

    public typealias Kernel = Windows.Kernel

#else

    public import POSIX

    public typealias Kernel = POSIX.Kernel

#endif

#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    public import POSIX_Kernel_Descriptor

    extension Kernel {

        public typealias Descriptor = POSIX.Kernel.Descriptor
    }
#elseif os(Windows)
    public import Windows_Kernel_Descriptor

    extension Kernel {

        public typealias Descriptor = Windows.Kernel.Descriptor
    }
#endif
