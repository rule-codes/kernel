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
    }
}

extension Memory.Allocation.Statistics.Delta {

    internal static func change(from earlier: Cardinal, to later: Cardinal) -> Difference {
        later >= earlier
            ? .positive(Difference.Magnitude(later.subtract.saturating(earlier)))
            : .negative(Difference.Magnitude(earlier.subtract.saturating(later)))
    }
}

extension Memory.Allocation.Statistics.Delta: Swift.Hashable {}
