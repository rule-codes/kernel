public import Cardinal

extension Memory.Allocation {

    public struct Histogram: Sendable {
        public let buckets: [Bucket]

        public init(values: [Int], buckets bucketCount: Cardinal) {
            guard bucketCount > .zero, let min = values.min(), let max = values.max() else {
                self.buckets = []
                return
            }
            let span = max - min + 1
            let bucketTotal = Swift.min(Int(clamping: bucketCount), span)
            let bucketSize = span / bucketTotal
            var result: [Bucket] = []
            result.reserveCapacity(bucketTotal)
            for i in (0..<bucketTotal) {
                let lo = min + i * bucketSize
                let hi = (i == bucketTotal - 1) ? max + 1 : lo + bucketSize
                result.append(Bucket(range: lo..<hi, count: 0))
            }
            for value in values {
                result[Swift.min((value - min) / bucketSize, bucketTotal - 1)].count += 1
            }
            self.buckets = result
        }
    }
}

extension Memory.Allocation.Histogram: Swift.Equatable {}
extension Memory.Allocation.Histogram: Swift.Hashable {}
