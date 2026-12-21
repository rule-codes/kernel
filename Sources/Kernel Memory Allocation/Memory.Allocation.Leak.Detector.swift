internal import Difference

extension Memory.Allocation.Leak {

    public final class Detector: Sendable {
        internal let baseline: Memory.Allocation.Statistics

        public init() {
            self.baseline = Memory.Allocation.Statistics.capture()
        }
    }
}

extension Memory.Allocation.Leak.Detector {

    public var detected: Bool {
        net.allocations > .zero
    }

    public func check(
        file: StaticString = #file,
        line: UInt = #line
    ) throws(Memory.Allocation.Leak.Error) {
        let netAllocs = net.allocations
        guard netAllocs == .zero else {
            throw .detected(
                allocations: netAllocs,
                bytes: delta().bytes,
                file: file,
                line: line
            )
        }
    }
}

extension Memory.Allocation.Leak.Detector {

    public var net: Net { Net(self) }
}

extension Memory.Allocation.Leak.Detector {

    public func delta() -> Memory.Allocation.Statistics.Delta {
        let current = Memory.Allocation.Statistics.capture()
        return Memory.Allocation.Statistics.delta(from: baseline, to: current)
    }
}
