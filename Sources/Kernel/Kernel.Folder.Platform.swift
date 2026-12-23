extension Kernel.Folder {

    enum Platform: Sendable, CaseIterable {
        case darwin
        case xdg
        case windows
    }
}

extension Kernel.Folder.Platform {

    static var current: Self {
        #if os(Windows)
            .windows
        #elseif canImport(Darwin)
            .darwin
        #else
            .xdg
        #endif
    }

    func isAbsolute(_ text: Swift.String) -> Bool {
        switch self {
        case .darwin, .xdg:
            return text.hasPrefix("/")

        case .windows:
            if text.hasPrefix("\\\\") { return true }
            let start = Swift.Array(text.prefix(3))
            return start.count == 3 && start[0].isLetter && start[1] == ":" && (start[2] == "\\" || start[2] == "/")
        }
    }

    func join(_ base: Swift.String, _ child: Swift.String) -> Swift.String {
        let separator: Swift.String = self == .windows ? "\\" : "/"
        return base.hasSuffix(separator) ? base + child : base + separator + child
    }
}
