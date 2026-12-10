#if os(Windows)

    public import Path

    extension Windows.Kernel.File.Flush {

        @inlinable
        public static func data(_ descriptor: borrowing Windows.Kernel.Descriptor) throws(Error) {
            try Microsoft.Windows.`32`.Kernel.File.Flush.flush(descriptor)
        }

        @inlinable
        public static func directory(path: borrowing Path.Borrowed) throws(Error) {
            _ = path
        }
    }

#endif
