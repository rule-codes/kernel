#if !os(Windows)
    extension Int {

        @inlinable
        public init(_ count: POSIX.Kernel.Thread.Count) {
            guard let value = Int(exactly: count.underlying.rawValue) else {
                preconditionFailure("Thread count is not representable as Int")
            }
            self = value
        }
    }
#else
    extension Int {

        @inlinable
        public init(_ count: Windows.Kernel.Thread.Count) {
            guard let value = Int(exactly: count.underlying.rawValue) else {
                preconditionFailure("Thread count is not representable as Int")
            }
            self = value
        }
    }
#endif
