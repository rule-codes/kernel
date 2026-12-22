public import Cardinal
import Difference
import Synchronization

extension Memory.Allocation.Peak {

    public final class Tracker: Sendable {
        // SAFETY: guards peak memory samples; sample() is a synchronous measuring call made from any thread around the measured code.
        private let state: Mutex<State>
        private let baseline: Memory.Allocation.Statistics
        private let baselineCount: Memory.Allocation.Count?

        public init() {
            self.baseline = Memory.Allocation.Statistics.capture()
            self.baselineCount = Self.callCount()
            self.state = Mutex(State())
        }
    }
}

extension Memory.Allocation.Peak.Tracker {
    fileprivate struct State: Sendable {
        var peakBytes: Cardinal = .zero
        var peakAllocations: Cardinal = .zero
        var samples: [Memory.Allocation.Statistics.Delta] = []
    }
}

extension Memory.Allocation.Peak.Tracker.State {

    fileprivate mutating func raise(to delta: Memory.Allocation.Statistics.Delta) {
        peakBytes = max(peakBytes, Memory.Allocation.Peak.Tracker.growth(delta.bytes))
        peakAllocations = max(peakAllocations, Memory.Allocation.Peak.Tracker.growth(delta.allocations))
    }
}

extension Memory.Allocation.Peak.Tracker {

    public func sample() {
        let delta = measured()

        state.withLock { state in
            state.samples.append(delta)
            state.raise(to: delta)
        }
    }

    public var samples: [Memory.Allocation.Statistics.Delta] {
        state.withLock { $0.samples }
    }

    public var current: Memory.Allocation.Statistics.Delta {
        measured()
    }

    public func reset() {
        state.withLock { state in
            state.samples.removeAll()
            state.peakBytes = 0
            state.peakAllocations = 0
        }
    }
}

extension Memory.Allocation.Peak.Tracker {

    private static func callCount() -> Memory.Allocation.Count? {
        do throws(Memory.Allocation.Count.Error) {
            return try Memory.Allocation.Count.capture()
        } catch {
            return nil
        }
    }

    private static func growth(_ change: Difference) -> Cardinal {
        change.polarity == .negative ? .zero : change.magnitude.value
    }

    private func finish() -> Memory.Allocation.Statistics {
        let delta = measured()
        let highest = state.withLock { state in
            state.raise(to: delta)
            return (bytes: state.peakBytes, allocations: state.peakAllocations)
        }
        return Memory.Allocation.Statistics(
            allocations: highest.allocations,
            deallocations: .zero,
            bytesAllocated: highest.bytes
        )
    }

    private func measured() -> Memory.Allocation.Statistics.Delta {
        let current = Memory.Allocation.Statistics.capture()
        let delta = Memory.Allocation.Statistics.delta(from: baseline, to: current)
        guard delta.scope == .process,
            let baselineCount,
            let count = Self.callCount()
        else { return delta }
        return Memory.Allocation.Statistics.Delta(
            allocations: .positive(Difference.Magnitude(count.since(baselineCount).calls)),
            deallocations: delta.deallocations,
            bytes: delta.bytes,
            availability: delta.availability,
            scope: delta.scope,
            instrumentation: delta.instrumentation
        )
    }
}

extension Memory.Allocation.Peak.Tracker {

    public var peak: Peak { Peak(self) }

    internal var highest: (bytes: Cardinal, allocations: Cardinal) {
        state.withLock { ($0.peakBytes, $0.peakAllocations) }
    }
}

extension Memory.Allocation.Peak.Tracker {

    public static func track<T, E: Swift.Error>(
        _ operation: (Memory.Allocation.Peak.Tracker) throws(E) -> T
    ) throws(E) -> (result: T, peak: Memory.Allocation.Statistics) {
        let tracker = Memory.Allocation.Peak.Tracker()
        let result = try operation(tracker)
        return (result, tracker.finish())
    }

    public static func track<T, E: Swift.Error>(
        _ operation: (Memory.Allocation.Peak.Tracker) async throws(E) -> T
    ) async throws(E) -> (result: T, peak: Memory.Allocation.Statistics) {
        let tracker = Memory.Allocation.Peak.Tracker()
        let result = try await operation(tracker)
        return (result, tracker.finish())
    }
}
