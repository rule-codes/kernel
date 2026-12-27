extension Memory.Allocation.Histogram {
    public struct Bucket: Sendable {
        public let range: ClosedRange<Int>
        public internal(set) var count: Int
    }
}

extension Memory.Allocation.Histogram.Bucket: Swift.Equatable {}
extension Memory.Allocation.Histogram.Bucket: Swift.Hashable {}
