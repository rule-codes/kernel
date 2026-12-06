#if os(Windows)

    public import Windows_Kernel_File

    extension Windows.Kernel.File {

        public typealias Copy = Microsoft.Windows.`32`.Kernel.File.Copy
    }

#endif
