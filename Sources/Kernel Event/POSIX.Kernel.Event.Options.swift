#if !os(Windows)
    extension POSIX.Kernel.Event {

        public struct Options: OptionSet, Sendable, Hashable {
            public let rawValue: UInt8

            public init(rawValue: UInt8) {
                self.rawValue = rawValue
            }
        }
    }

    extension POSIX.Kernel.Event.Options {

        public static let error = Self(rawValue: 1 << 0)

        public static let hangup = Self(rawValue: 1 << 1)

        public static func hangup(_ interest: POSIX.Kernel.Event.Interest) -> Self {
            var options: Self = []
            if interest.contains(.read) { options.insert(Self(rawValue: 1 << 2)) }
            if interest.contains(.write) { options.insert(Self(rawValue: 1 << 3)) }
            return options
        }
    }

    extension POSIX.Kernel.Event.Options: CustomStringConvertible {
        public var description: Swift.String {
            var text = ""
            write(to: &text)
            return text
        }

        func write(to text: inout Swift.String) {
            var separator = ""
            func name(_ name: Swift.String, if option: Self) {
                guard contains(option) else { return }
                text += separator
                text += name
                separator = "|"
            }
            name("error", if: .error)
            name("hangup", if: .hangup)
            name("readHangup", if: .hangup(.read))
            name("writeHangup", if: .hangup(.write))
            if separator.isEmpty { text += "none" }
        }
    }
#endif
