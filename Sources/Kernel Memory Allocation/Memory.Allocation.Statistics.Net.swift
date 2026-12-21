public import Difference

extension Memory.Allocation.Statistics {

    public struct Net: Sendable {
        private let stats: Memory.Allocation.Statistics
        init(_ stats: Memory.Allocation.Statistics) { self.stats = stats }
    }
}

extension Memory.Allocation.Statistics.Net {
    public var allocations: Difference {
        Memory.Allocation.Statistics.Delta.change(from: stats.deallocations, to: stats.allocations)
    }
}
