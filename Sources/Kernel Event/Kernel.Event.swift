public import Tagged

extension Kernel {

    public struct Event: Sendable, Equatable {

        public let id: ID

        public let interest: Interest

        public let flags: Options

        public init(id: ID, interest: Interest, flags: Options = []) {
            self.id = id
            self.interest = interest
            self.flags = flags
        }
    }
}

extension Kernel.Event {

    public typealias ID = Tagged<Kernel.Event, UInt>
}

extension Kernel.Event {

    /// A number of events, such as how many one poll may return.
    public typealias Count = Tagged<Kernel.Event, Cardinal>
}

extension Kernel.Event {

    public static let empty = Self(id: ID(_unchecked: 0), interest: [], flags: [])
}

extension Kernel.Event: CustomStringConvertible {
    public var description: Swift.String {
        var parts = ["Event(id: \(id), interest: \(interest)"]
        if !flags.isEmpty {
            parts.append(", flags: \(flags)")
        }
        return parts.joined() + ")"
    }
}
