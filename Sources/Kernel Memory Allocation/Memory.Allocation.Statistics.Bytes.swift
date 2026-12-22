public import Cardinal

extension Memory.Allocation.Statistics {

    public struct Bytes: Sendable {
        private let stats: Memory.Allocation.Statistics
        init(_ stats: Memory.Allocation.Statistics) { self.stats = stats }
    }
}

extension Memory.Allocation.Statistics.Bytes {
    public var allocated: Cardinal { stats.allocatedBytes }
}

extension Memory.Allocation.Statistics.Bytes: Swift.Equatable {}
extension Memory.Allocation.Statistics.Bytes: Swift.Hashable {}
