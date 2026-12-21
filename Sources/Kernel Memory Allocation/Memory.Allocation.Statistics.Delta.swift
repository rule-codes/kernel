internal import Cardinal
public import Difference

extension Memory.Allocation.Statistics {

    public struct Delta: Sendable, Equatable {
        public let allocations: Difference
        public let deallocations: Difference
        public let bytes: Difference
        public let availability: Memory.Allocation.Statistics.Availability
        public let scope: Memory.Allocation.Statistics.Scope
        public let instrumentation: Memory.Allocation.Statistics.Instrumentation

        internal init(
            allocations: Difference,
            deallocations: Difference,
            bytes: Difference,
            availability: Memory.Allocation.Statistics.Availability,
            scope: Memory.Allocation.Statistics.Scope,
            instrumentation: Memory.Allocation.Statistics.Instrumentation
        ) {
            self.allocations = allocations
            self.deallocations = deallocations
            self.bytes = bytes
            self.availability = availability
            self.scope = scope
            self.instrumentation = instrumentation
        }
    }
}

extension Memory.Allocation.Statistics.Delta {

    public var net: Difference { allocations - deallocations }
}

extension Memory.Allocation.Statistics.Delta {

    internal static func change(from earlier: Cardinal, to later: Cardinal) -> Difference {
        later >= earlier
            ? .positive(Difference.Magnitude(later.subtract.saturating(earlier)))
            : .negative(Difference.Magnitude(earlier.subtract.saturating(later)))
    }
}
