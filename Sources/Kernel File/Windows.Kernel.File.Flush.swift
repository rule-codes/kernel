#if os(Windows)

    extension Windows.Kernel.File.Flush {

        @inlinable
        public static func data(_ descriptor: borrowing Windows.Kernel.Descriptor) throws(Error) {
            try flush(descriptor)
        }

        @inlinable
        public static func full(_ descriptor: borrowing Windows.Kernel.Descriptor) throws(Error) {
            try flush(descriptor)
        }
    }

#endif
