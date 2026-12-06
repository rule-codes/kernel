#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)

    extension POSIX.Kernel.File.Flush {

        @inlinable
        public static func data(_ descriptor: borrowing POSIX.Kernel.Descriptor) throws(Error) {
            try ISO.`9945`.Kernel.File.Flush.data(descriptor)
        }

    }

#endif
