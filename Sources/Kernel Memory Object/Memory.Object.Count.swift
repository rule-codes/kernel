public import Cardinal
internal import Swift_Runtime_Shims

extension Memory.Object {

    public struct Count: Sendable, Hashable {

        public let retains: Cardinal

        public let releases: Cardinal

        public let allocations: Cardinal

        public init(retains: Cardinal = .zero, releases: Cardinal = .zero, allocations: Cardinal = .zero) {
            self.retains = retains
            self.releases = releases
            self.allocations = allocations
        }
    }
}

extension Memory.Object.Count {

    public static func capture() throws(Error) -> Self {
        var count = swift_object_count()
        guard unsafe swift_object_count_capture(&count) else { throw .unavailable }
        return Self(
            retains: Cardinal(UInt(count.retains)),
            releases: Cardinal(UInt(count.releases)),
            allocations: Cardinal(UInt(count.allocations))
        )
    }

    public func since(_ earlier: Self) -> Self {
        Self(
            retains: retains.subtract.saturating(earlier.retains),
            releases: releases.subtract.saturating(earlier.releases),
            allocations: allocations.subtract.saturating(earlier.allocations)
        )
    }
}
