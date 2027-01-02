public import Cardinal

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    internal import Apple_Darwin_Memory_Shims
#elseif os(Linux)
    internal import Linux_Kernel_Memory_Shims
#endif

extension Memory.Allocation {

    public struct Count: Sendable, Hashable {

        public let calls: Cardinal

        public let bytes: Cardinal

        public init(calls: Cardinal = .zero, bytes: Cardinal = .zero) {
            self.calls = calls
            self.bytes = bytes
        }
    }
}

extension Memory.Allocation.Count {

    public static func capture() throws(Error) -> Self {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            let count = darwin_allocation_count_process()
            return Self(calls: Cardinal(UInt(count.calls)), bytes: Cardinal(UInt(count.bytes)))
        #elseif os(Linux)
            let count = tracking_process()
            return Self(calls: Cardinal(UInt(count.calls)), bytes: Cardinal(UInt(count.bytes)))
        #else
            throw .unavailable
        #endif
    }

    public static func measure<Failure: Swift.Error>(
        _ body: () throws(Failure) -> Void
    ) throws(Failure) -> Self {
        let before = thread()
        try body()
        return thread().since(before)
    }

    public func since(_ earlier: Self) -> Self {
        Self(calls: calls.subtract.saturating(earlier.calls), bytes: bytes.subtract.saturating(earlier.bytes))
    }

    private static func thread() -> Self {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            let count = darwin_allocation_count_thread()
            return Self(calls: Cardinal(UInt(count.calls)), bytes: Cardinal(UInt(count.bytes)))
        #elseif os(Linux)
            let count = unsafe tracking_thread_counters().pointee.called
            return Self(calls: Cardinal(UInt(count.calls)), bytes: Cardinal(UInt(count.bytes)))
        #else
            return Self()
        #endif
    }
}
