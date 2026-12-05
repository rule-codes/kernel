#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)

    extension POSIX.Kernel.File.Flush {

        @inlinable
        public static func data(_ descriptor: borrowing POSIX.Kernel.Descriptor) throws(Error) {
            try ISO.`9945`.Kernel.File.Flush.data(descriptor)
        }

    }

#endif

#if os(Windows)

    public import Path

    extension Kernel.File.Flush {

        @inlinable
        public static func data(_ descriptor: borrowing Kernel.Descriptor) throws(Error) {
            try Windows.`32`.Kernel.File.Flush.flush(descriptor)
        }

        @inlinable
        public static func directory(path: borrowing Path.Borrowed) throws(Error) {
            _ = path
        }
    }

#endif
