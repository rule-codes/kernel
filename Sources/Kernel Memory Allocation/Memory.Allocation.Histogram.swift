public import Cardinal

extension Memory.Allocation {

    public struct Histogram: Sendable {
        public let buckets: [Bucket]

        public init(values: [Int], buckets bucketCount: Cardinal) {
            let sorted = values.sorted()
            guard bucketCount > .zero, let min = sorted.first, let max = sorted.last else {
                self.buckets = []
                return
            }
            let span = max - min + 1
            let bucketTotal = Swift.min(Int(clamping: bucketCount), span)
            let bucketSize = span / bucketTotal
            var result: [Bucket] = []
            result.reserveCapacity(bucketTotal)
            var position = 0
            for i in (0..<bucketTotal) {
                let lo = min + i * bucketSize
                let hi = (i == bucketTotal - 1) ? max + 1 : lo + bucketSize
                var count = 0
                while position < sorted.count, sorted[position] < hi {
                    if sorted[position] >= lo { count += 1 }
                    position += 1
                }
                result.append(Bucket(range: lo..<hi, count: count))
            }
            self.buckets = result
        }
    }
}
