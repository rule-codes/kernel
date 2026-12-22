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
            var text = ""
            text.reserveCapacity(64)
            text += "Event(id: "
            text += id.description
            text += ", interest: "
            interest.write(to: &text)
            if !flags.isEmpty {
                text += ", flags: "
                flags.write(to: &text)
            }
            text += ")"
            return text
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Event: Swift.Hashable {}
#endif
