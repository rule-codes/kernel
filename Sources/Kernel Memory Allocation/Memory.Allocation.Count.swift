public import Cardinal

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    internal import Apple_Darwin
    internal import Apple_Darwin_Memory
#elseif os(Linux)
    internal import Linux_Kernel_Memory_Standard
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
            let count = Apple.Darwin.Memory.Allocation.Count.capture()
            return Self(calls: count.calls, bytes: count.bytes)
        #elseif os(Linux)
            let count = Linux.Kernel.Memory.Allocation.Count.capture()
            return Self(calls: count.calls, bytes: count.bytes)
        #else
            throw .unavailable
        #endif
    }

    public static func measure<Failure: Swift.Error>(
        _ body: () throws(Failure) -> Void
    ) throws(Failure) -> Self {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            let count = try Apple.Darwin.Memory.Allocation.Count.measure(body)
            return Self(calls: count.calls, bytes: count.bytes)
        #elseif os(Linux)
            let count = try Linux.Kernel.Memory.Allocation.Count.measure(body)
            return Self(calls: count.calls, bytes: count.bytes)
        #else
            try body()
            return Self()
        #endif
    }

    public func since(_ earlier: Self) -> Self {
        Self(calls: calls.subtract.saturating(earlier.calls), bytes: bytes.subtract.saturating(earlier.bytes))
    }
}
