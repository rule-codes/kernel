#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)

    extension POSIX.Kernel.File.Flush {

        @inlinable
        public static func data(_ descriptor: borrowing POSIX.Kernel.Descriptor) throws(Error) {
            try ISO.`9945`.Kernel.File.Flush.data(descriptor)
        }

        public static func full(_ descriptor: borrowing POSIX.Kernel.Descriptor) throws(Error) {
            #if os(Linux)
                try POSIX.Kernel.File.Flush.flush(descriptor)
            #else
                do throws(Error) {
                    try ISO.`9945`.Kernel.File.Flush.full(descriptor)
                } catch {
                    guard error.code == .ENOTSUP || error.code == .ENOTTY || error.code == .EINVAL else { throw error }
                    try POSIX.Kernel.File.Flush.flush(descriptor)
                }
            #endif
        }

    }

#endif
