#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    public import POSIX_Kernel_System

    extension POSIX.Kernel {

        /// The running system's identification: `uname()` on POSIX systems.
        public typealias Name = ISO.`9945`.Kernel.Name
    }
#endif
