extension Memory.Allocation.Histogram {
    public struct Bucket: Sendable {
        public let range: Range<Int>
        public internal(set) var count: Int
    }
}
