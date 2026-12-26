#if !os(Windows)
    extension POSIX.Kernel.Event {

        public struct Interest: OptionSet, Sendable, Hashable {
            public let rawValue: UInt16

            public init(rawValue: UInt16) {
                self.rawValue = rawValue
            }
        }
    }

    extension POSIX.Kernel.Event.Interest {

        public static let read = Self(rawValue: 1 << 0)

        public static let write = Self(rawValue: 1 << 1)

        public static let priority = Self(rawValue: 1 << 2)

        public static let timer = Self(rawValue: 1 << 8)

        public static let readable = Self(rawValue: 1 << 9)

        public static let hangup = Self(rawValue: 1 << 10)
    }

    extension POSIX.Kernel.Event.Interest: CustomStringConvertible {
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
            name("read", if: .read)
            name("write", if: .write)
            name("priority", if: .priority)
            name("timer", if: .timer)
            name("readable", if: .readable)
            name("hangup", if: .hangup)
            #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
                name("change", if: .change)
                name("attributes", if: .attributes)
                name("rename", if: .rename)
                name("delete", if: .delete)
                name("revoke", if: .revoke)
            #endif
            if separator.isEmpty { text += "none" }
        }
    }

    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        extension POSIX.Kernel.Event.Interest {

            public static let change = Self(rawValue: 1 << 3)

            public static let attributes = Self(rawValue: 1 << 4)

            public static let rename = Self(rawValue: 1 << 5)

            public static let delete = Self(rawValue: 1 << 6)

            public static let revoke = Self(rawValue: 1 << 7)

            public static let vnode: Self = [.change, .attributes, .rename, .delete, .revoke]
        }

    #endif
#endif

#if !os(Windows)
    #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

        import Cardinal
        import Darwin_Kernel

        extension POSIX.Kernel.Event.Interest {

            init(_ notes: Darwin.Kernel.Event.Queue.Filter.Flags) {
                self = []
                if notes.contains(.write) || notes.contains(.extend) { insert(.change) }
                if notes.contains(.attrib) || notes.contains(.link) { insert(.attributes) }
                if notes.contains(.rename) { insert(.rename) }
                if notes.contains(.delete) { insert(.delete) }
                if notes.contains(.revoke) { insert(.revoke) }
            }
        }

    #endif
#endif
