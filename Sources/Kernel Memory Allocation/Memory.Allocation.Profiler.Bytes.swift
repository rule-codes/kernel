public import Difference
import Synchronization

extension Memory.Allocation.Profiler {

    public struct Bytes: Sendable {
        private let profiler: Memory.Allocation.Profiler

        internal init(_ profiler: Memory.Allocation.Profiler) {
            self.profiler = profiler
        }
    }
}

extension Memory.Allocation.Profiler.Bytes {

    public var mean: Double {
        profiler.measurements.withLock { m in
            guard !m.isEmpty else { return 0 }
            let total = m.reduce(0.0) { $0 + Memory.Allocation.Profiler.real($1.bytes) }
            return total / Double(m.count)
        }
    }

    public var median: Difference {
        percentile(50)
    }

    public func percentile(_ p: some BinaryInteger) -> Difference {
        profiler.measurements.withLock { m in
            guard !m.isEmpty else { return .zero }

            let sorted = m.map(\.bytes).sorted()
            let index = Int(Double(sorted.count) * Double(p) / 100.0)
            return sorted[min(index, sorted.endIndex - 1)]
        }
    }
}
