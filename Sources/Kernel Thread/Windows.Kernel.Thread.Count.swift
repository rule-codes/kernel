#if os(Windows)
    extension Windows.Kernel.Thread {

        public typealias Count = Tagged<Windows.Kernel.Thread, Cardinal>
    }

    extension Windows.Kernel.Thread.Count {

        @inlinable
        public init(_ processorCount: Int) {
            guard let count = UInt(exactly: processorCount) else {
                preconditionFailure("Thread count must be nonnegative")
            }
            self.init(_unchecked: Cardinal(count))
        }
    }

#endif
