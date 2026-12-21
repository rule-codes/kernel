public import Difference

extension Memory.Allocation.Leak.Detector {

    public struct Net: Sendable {
        private let detector: Memory.Allocation.Leak.Detector

        internal init(_ detector: Memory.Allocation.Leak.Detector) {
            self.detector = detector
        }
    }
}

extension Memory.Allocation.Leak.Detector.Net {

    public var allocations: Difference {
        Memory.Allocation.Statistics.delta(
            from: detector.baseline,
            to: Memory.Allocation.Statistics.capture()
        ).net
    }
}
