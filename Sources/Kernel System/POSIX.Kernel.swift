#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    public import POSIX_Kernel_System

    extension POSIX.Kernel {

        public typealias Name = ISO.`9945`.Kernel.Name
    }
#endif
