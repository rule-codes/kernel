extension Kernel.Folder {

    enum Known: Sendable, Hashable {
        case profile
        case roaming
        case local
        case documents
        case downloads
        case desktop
    }
}
