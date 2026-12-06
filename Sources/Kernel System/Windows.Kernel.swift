#if os(Windows)
    public import Windows_32_Kernel_System

    extension Windows.Kernel {

        /// The running system's identification: the registry's version and `GetNativeSystemInfo`.
        public typealias Name = Microsoft.Windows.`32`.Kernel.Name
    }
#endif
