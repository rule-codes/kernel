public import Cardinal
import Difference
import Synchronization

extension Memory.Allocation {

    public final class Profiler: Sendable {
        // SAFETY: guards allocation measurements appended by profile(), whose synchronous overload measures a synchronous operation.
        internal let measurements: Mutex<[Memory.Allocation.Statistics.Delta]>

        public init() {
            self.measurements = Mutex([])
        }
    }
}

extension Memory.Allocation.Profiler {

    @discardableResult
    public func profile<T, E: Swift.Error>(
        _ operation: () throws(E) -> T
    ) throws(E) -> T {
        let (result, stats) = try Memory.Allocation.Tracker.measure(operation)

        measurements.withLock { m in
            m.append(stats)
        }

        return result
    }

    @discardableResult
    nonisolated(nonsending)
        public func profile<T, E: Swift.Error>(
            _ operation: nonisolated(nonsending) () async throws(E) -> T
        ) async throws(E) -> T
    {
        let (result, stats) = try await Memory.Allocation.Tracker.measure(operation)

        measurements.withLock { m in
            m.append(stats)
        }

        return result
    }
}

extension Memory.Allocation.Profiler {

    public var count: Int {
        measurements.withLock { $0.count }
    }

    public var all: [Memory.Allocation.Statistics.Delta] {
        measurements.withLock { $0 }
    }

    public func reset() {
        measurements.withLock { m in
            m.removeAll()
        }
    }
}

extension Memory.Allocation.Profiler {

    public var bytes: Bytes { Bytes(self) }

    public var allocations: Allocations { Allocations(self) }
}

extension Memory.Allocation.Profiler {

    public func histogram(buckets: Cardinal = 10) -> Memory.Allocation.Histogram {
        measurements.withLock { m in
            Memory.Allocation.Histogram(values: m.compactMap { Int(exactly: $0.bytes) }, buckets: buckets)
        }
    }
}

extension Memory.Allocation.Profiler {

    internal static func real(_ change: Difference) -> Double {
        let magnitude = Double(UInt(change.magnitude.value))
        return change.polarity == .negative ? -magnitude : magnitude
    }
}
