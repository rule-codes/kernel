public import Cardinal

extension Memory.Allocation {

    public struct Histogram: Sendable {
        public let buckets: [Bucket]

        public init(values: [Int], buckets bucketCount: Cardinal) {
            guard bucketCount > .zero, let min = values.min(), let max = values.max() else {
                self.buckets = []
                return
            }
            let low = Int128(min)
            let span = Int128(max) &- low &+ 1
            let total = Swift.max(1, Swift.min(Int128(Int(clamping: bucketCount)), span))
            let size = Swift.max(1, span / total)
            var result: [Bucket] = []
            result.reserveCapacity(Int(clamping: total))
            var start = low
            while start <= Int128(max) {
                let last = Int128(result.count) &+ 1 == total ? Int128(max) : start &+ size &- 1
                result.append(Bucket(range: Int(clamping: start)...Int(clamping: last), count: 0))
                start = last &+ 1
            }
            for value in values {
                let position = (Int128(value) &- low) / size
                result[Int(clamping: Swift.min(position, total &- 1))].count &+= 1
            }
            self.buckets = result
        }
    }
}

extension Memory.Allocation.Histogram: Swift.Equatable {}
extension Memory.Allocation.Histogram: Swift.Hashable {}
