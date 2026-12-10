#if !os(Windows)
    public import Tagged

    extension POSIX.Kernel {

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

    extension POSIX.Kernel.Event {

        public typealias ID = Tagged<POSIX.Kernel.Event, UInt>
    }

    extension POSIX.Kernel.Event {

        public typealias Count = Tagged<POSIX.Kernel.Event, Cardinal>
    }

    extension POSIX.Kernel.Event {

        public static let empty = Self(id: ID(_unchecked: 0), interest: [], flags: [])
    }

    extension POSIX.Kernel.Event: CustomStringConvertible {
        public var description: Swift.String {
            var parts = ["Event(id: \(id), interest: \(interest)"]
            if !flags.isEmpty {
                parts.append(", flags: \(flags)")
            }
            return parts.joined() + ")"
        }
    }
#endif
