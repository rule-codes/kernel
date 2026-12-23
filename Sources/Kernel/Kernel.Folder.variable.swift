extension Kernel.Folder {

    func text(reading: Reading) -> Swift.String? {
        switch reading.platform {
        case .darwin: darwin(reading)
        case .xdg: xdg(reading)
        case .windows: windows(reading)
        }
    }

    private func darwin(_ reading: Reading) -> Swift.String? {
        switch self {
        case .home: Self.home(reading)
        case .caches: Self.home("Library/Caches", reading)
        case .settings, .data, .state: Self.home("Library/Application Support", reading)
        case .logs: Self.home("Library/Logs", reading)
        case .temporary: Self.variable("TMPDIR", reading) ?? "/tmp"
        case .documents: Self.home("Documents", reading)
        case .downloads: Self.home("Downloads", reading)
        case .desktop: Self.home("Desktop", reading)
        }
    }

    private func xdg(_ reading: Reading) -> Swift.String? {
        switch self {
        case .home: Self.home(reading)
        case .caches: Self.base("XDG_CACHE_HOME", or: ".cache", reading)
        case .settings: Self.base("XDG_CONFIG_HOME", or: ".config", reading)
        case .data: Self.base("XDG_DATA_HOME", or: ".local/share", reading)
        case .state, .logs: Self.base("XDG_STATE_HOME", or: ".local/state", reading)
        case .temporary: Self.variable("TMPDIR", reading) ?? "/tmp"
        case .documents: Self.user("XDG_DOCUMENTS_DIR", reading)
        case .downloads: Self.user("XDG_DOWNLOAD_DIR", reading)
        case .desktop: Self.user("XDG_DESKTOP_DIR", reading)
        }
    }

    private func windows(_ reading: Reading) -> Swift.String? {
        switch self {
        case .home: Self.home(reading)
        case .caches, .state, .logs: Self.local(reading)
        case .settings, .data: Self.variable("APPDATA", reading) ?? Self.known(.roaming, reading)

        case .temporary:
            Self.variable("TMP", reading) ?? Self.variable("TEMP", reading)
                ?? Self.local(reading).map { reading.platform.join($0, "Temp") }

        case .documents: Self.known(.documents, reading)
        case .downloads: Self.known(.downloads, reading)
        case .desktop: Self.known(.desktop, reading)
        }
    }

    private static func variable(_ name: Swift.String, _ reading: Reading) -> Swift.String? {
        guard let value = reading.variable(name), reading.platform.isAbsolute(value) else { return nil }
        return value
    }

    private static func known(_ folder: Known, _ reading: Reading) -> Swift.String? {
        guard let value = reading.known(folder), reading.platform.isAbsolute(value) else { return nil }
        return value
    }

    private static func local(_ reading: Reading) -> Swift.String? {
        variable("LOCALAPPDATA", reading) ?? known(.local, reading)
    }

    private static func home(_ reading: Reading) -> Swift.String? {
        if reading.platform == .windows {
            return variable("USERPROFILE", reading) ?? known(.profile, reading)
        }
        if let home = variable("HOME", reading) { return home }
        guard let home = reading.account(), reading.platform.isAbsolute(home) else { return nil }
        return home
    }

    private static func home(_ child: Swift.String, _ reading: Reading) -> Swift.String? {
        home(reading).map { reading.platform.join($0, child) }
    }

    private static func base(_ name: Swift.String, or child: Swift.String, _ reading: Reading) -> Swift.String? {
        variable(name, reading) ?? home(child, reading)
    }

    private static func user(_ name: Swift.String, _ reading: Reading) -> Swift.String? {
        guard let settings = base("XDG_CONFIG_HOME", or: ".config", reading),
            let text = reading.contents(reading.platform.join(settings, "user-dirs.dirs"))
        else { return nil }
        let home = home(reading)
        var found: Swift.String?
        for line in text.split(whereSeparator: \.isNewline) {
            guard var value = assigned(to: name, in: line) else { continue }
            if value == "$HOME" || value.hasPrefix("$HOME/") {
                guard let home else { continue }
                let child = value.dropFirst("$HOME/".count)
                value = child.isEmpty ? home : reading.platform.join(home, Swift.String(child))
            }
            guard reading.platform.isAbsolute(value) else { continue }
            found = value
        }
        guard var found else { return nil }
        while found.count > 1, found.hasSuffix("/") { found.removeLast() }
        return found == home ? nil : found
    }

    private static func assigned(to name: Swift.String, in line: Swift.Substring) -> Swift.String? {
        var rest = line.drop(while: \.isWhitespace)
        guard rest.hasPrefix(name) else { return nil }
        rest = rest.dropFirst(name.count).drop(while: \.isWhitespace)
        guard rest.first == "=" else { return nil }
        rest = rest.dropFirst().drop(while: \.isWhitespace)
        guard rest.first == "\"" else { return nil }
        var value = ""
        var escaped = false
        for character in rest.dropFirst() {
            if escaped {
                value.append(character)
                escaped = false
            } else if character == "\\" {
                escaped = true
            } else if character == "\"" {
                return value
            } else {
                value.append(character)
            }
        }
        return nil
    }
}
