#if os(Windows)
    public import Microsoft_Windows_32_Kernel_System

    extension Windows.Kernel {

        public typealias Name = Microsoft.Windows.`32`.Kernel.Name
    }
#endif
