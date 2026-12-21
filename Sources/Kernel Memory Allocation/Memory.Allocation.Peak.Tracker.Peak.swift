public import Cardinal

extension Memory.Allocation.Peak.Tracker {

    public struct Peak: Sendable {
        private let tracker: Memory.Allocation.Peak.Tracker

        internal init(_ tracker: Memory.Allocation.Peak.Tracker) {
            self.tracker = tracker
        }
    }
}

extension Memory.Allocation.Peak.Tracker.Peak {

    public var bytes: Cardinal {
        tracker.highest.bytes
    }

    public var allocations: Cardinal {
        tracker.highest.allocations
    }
}
