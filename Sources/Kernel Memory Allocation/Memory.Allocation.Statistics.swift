public import Cardinal

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    internal import Apple_Darwin
    internal import Apple_Darwin_Memory
#elseif os(Linux)
    internal import Linux_Kernel_Memory_Standard
#endif

extension Memory.Allocation {

    public struct Statistics: Sendable, Equatable {
        public let allocations: Cardinal
        public let deallocations: Cardinal
        @usableFromInline
        internal let allocatedBytes: Cardinal
        public let availability: Availability
        public let scope: Scope
        public let instrumentation: Instrumentation

        public init(
            allocations: Cardinal = .zero,
            deallocations: Cardinal = .zero,
            bytesAllocated: Cardinal = .zero,
            availability: Availability = .unavailable,
            scope: Scope = .none,
            instrumentation: Instrumentation = .none
        ) {
            self.allocations = allocations
            self.deallocations = deallocations
            self.allocatedBytes = bytesAllocated
            self.availability = availability
            self.scope = scope
            self.instrumentation = instrumentation
        }
    }
}

extension Memory.Allocation.Statistics {
    public var bytes: Bytes { Bytes(self) }
    public var net: Net { Net(self) }
}

extension Memory.Allocation.Statistics {

    public static func capture() -> Self {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            let statistics = Apple.Darwin.Memory.Allocation.Statistics.capture()
            return Self(
                allocations: Cardinal(UInt(clamping: statistics.blocksInUse)),
                deallocations: .zero,
                bytesAllocated: Cardinal(UInt(clamping: statistics.bytesInUse)),
                availability: .available,
                scope: .process,
                instrumentation: .snapshot
            )
        #elseif os(Linux)
            let statistics = Linux.Memory.Allocation.Statistics.capture()
            return Self(
                allocations: statistics.allocations,
                deallocations: statistics.deallocations,
                bytesAllocated: statistics.bytesAllocated,
                availability: .available,
                scope: .thread,
                instrumentation: .interposed
            )
        #else
            return Self()
        #endif
    }

    public static func delta(from baseline: Self, to current: Self) -> Delta {
        Delta(
            allocations: Delta.change(from: baseline.allocations, to: current.allocations),
            deallocations: Delta.change(from: baseline.deallocations, to: current.deallocations),
            bytes: Delta.change(from: baseline.bytes.allocated, to: current.bytes.allocated),
            availability:
                baseline.availability == .available && current.availability == .available
                ? .available : .unavailable,
            scope: baseline.scope == current.scope ? current.scope : .none,
            instrumentation:
                baseline.instrumentation == current.instrumentation
                ? current.instrumentation : .none
        )
    }

}
