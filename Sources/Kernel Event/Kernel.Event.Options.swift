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

    /// The peer closed its side for the directions in `interest`: `.read` for the read side,
    /// `.write` for the write side. Other members of `interest` add nothing.
    public static func hangup(_ interest: POSIX.Kernel.Event.Interest) -> Self {
        var options: Self = []
        if interest.contains(.read) { options.insert(Self(rawValue: 1 << 2)) }
        if interest.contains(.write) { options.insert(Self(rawValue: 1 << 3)) }
        return options
    }

    @available(*, deprecated, message: "rewrite: hangup(.read)")
    public static var readHangup: Self { .hangup(.read) }

    @available(*, deprecated, message: "rewrite: hangup(.write)")
    public static var writeHangup: Self { .hangup(.write) }
}

extension POSIX.Kernel.Event.Options: CustomStringConvertible {
    public var description: Swift.String {
        var parts: [Swift.String] = []
        if contains(.error) { parts.append("error") }
        if contains(.hangup) { parts.append("hangup") }
        if contains(.hangup(.read)) { parts.append("readHangup") }
        if contains(.hangup(.write)) { parts.append("writeHangup") }
        return parts.isEmpty ? "none" : parts.joined(separator: "|")
    }
}
