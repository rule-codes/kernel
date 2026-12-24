public import Cardinal

extension Memory.Allocation.Trace {

    public struct Stack: Sendable, Equatable {

        public let frames: [Frame]

        public let calls: Cardinal

        public let bytes: Cardinal

        public init(frames: [Frame], calls: Cardinal, bytes: Cardinal) {
            self.frames = frames
            self.calls = calls
            self.bytes = bytes
        }
    }
}
