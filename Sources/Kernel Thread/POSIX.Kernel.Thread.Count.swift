#if !os(Windows)
    extension POSIX.Kernel.Thread.Count {

        @inlinable
        public init(_ processorCount: Int) {
            guard let count = UInt(exactly: processorCount) else {
                preconditionFailure("Thread count must be nonnegative")
            }
            self.init(_unchecked: Cardinal(count))
        }
    }
#endif
