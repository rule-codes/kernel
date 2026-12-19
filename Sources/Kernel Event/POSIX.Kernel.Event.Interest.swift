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
    }

    extension POSIX.Kernel.Event.Interest: CustomStringConvertible {
        public var description: Swift.String {
            var parts: [Swift.String] = []
            if contains(.read) { parts.append("read") }
            if contains(.write) { parts.append("write") }
            if contains(.priority) { parts.append("priority") }
            if contains(.timer) { parts.append("timer") }
            #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
                if contains(.change) { parts.append("change") }
                if contains(.attributes) { parts.append("attributes") }
                if contains(.rename) { parts.append("rename") }
                if contains(.delete) { parts.append("delete") }
                if contains(.revoke) { parts.append("revoke") }
            #endif
            return parts.isEmpty ? "none" : parts.joined(separator: "|")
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
