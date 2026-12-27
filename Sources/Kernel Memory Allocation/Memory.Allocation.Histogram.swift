public import Cardinal

extension Memory.Allocation {

    public struct Histogram: Sendable {
        public let buckets: [Bucket]

        public init(values: [Int], buckets bucketCount: Cardinal) {
            guard bucketCount > .zero, let min = values.min(), let max = values.max() else {
                self.buckets = []
                return
            }
            let reach = UInt(bitPattern: max &- min)
            let wanted = UInt(bucketCount)
            let total = Swift.max(1, wanted > reach ? reach &+ 1 : wanted)
            let size = Swift.max(1, reach / total &+ (reach % total &+ 1 == total ? 1 : 0))
            var result: [Bucket] = []
            result.reserveCapacity(Int(clamping: total))
            var start = min
            for number in 1...total {
                let last = number == total ? max : start &+ Int(bitPattern: size &- 1)
                result.append(Bucket(range: start...last, count: 0))
                start = last &+ 1
            }
            for value in values {
                let position = UInt(bitPattern: value &- min) / size
                result[Int(clamping: Swift.min(position, total &- 1))].count &+= 1
            }
            self.buckets = result
        }
    }
}

extension Memory.Allocation.Histogram: Swift.Equatable {}
extension Memory.Allocation.Histogram: Swift.Hashable {}
