extension Random {
    public struct System {
        public init() {}
    }
}

extension Random.System: Random.Generator {
    public mutating func fill(_ bytes: inout MutableRawSpan) throws(Random.Error) {
        try Random.fill(&bytes)
    }
}

extension Random.System: Swift.Equatable {}
extension Random.System: Swift.Hashable {}
