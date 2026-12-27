public import Path

extension Kernel {

    public enum Folder: Sendable, Hashable, CaseIterable {
        case home
        case caches
        case settings
        case data
        case state
        case logs
        case temporary
        case documents
        case downloads
        case desktop
    }
}

extension Kernel.Folder {

    public var path: Path? {
        path(reading: .system)
    }

    func path(reading: Reading) -> Path? {
        guard let text = text(reading: reading) else { return nil }
        do {
            return try Path(validating: text)
        } catch {
            return nil
        }
    }
}
