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

        public init(calls: Cardinal = .zero) {
            self.calls = calls
        }
    }
}

extension Memory.Allocation.Count {

    public static func capture() throws(Error) -> Self {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            Self(calls: Apple.Darwin.Memory.Allocation.Count.capture().calls)
        #elseif os(Linux)
            Self(calls: Linux.Memory.Allocation.Count.capture().calls)
        #else
            throw .unavailable
        #endif
    }

    public func since(_ earlier: Self) -> Self {
        Self(calls: calls.subtract.saturating(earlier.calls))
    }
}
