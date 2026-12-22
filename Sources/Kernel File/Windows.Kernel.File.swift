#if os(Windows)

    extension Windows.Kernel.File {

        public typealias Direct = Microsoft.Windows32.Kernel.File.Direct
    }

    extension Windows.Kernel.File {

        public typealias Handle = Microsoft.Windows32.Kernel.File.Handle
    }

#endif
