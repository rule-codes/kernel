public import Ordinal

extension Kernel.Thread.Spawn.Options {

    public func numbered(_ position: Tagged<Kernel.Thread, Ordinal>) -> Self {
        guard let name else { return self }
        let suffix = "-\(position.ordinal)"
        var numbered = self
        numbered.name = Self.stem(name, leaving: suffix.utf8.count) + suffix
        return numbered
    }

    static func stem(_ name: Swift.String, leaving length: Int) -> Swift.String {
        #if os(Windows)
            Swift.String(name.prefix { !$0.utf8.contains(0) })
        #else
            cut(name, to: Kernel.Thread.Spawn.Label.limit - length)
        #endif
    }
}
