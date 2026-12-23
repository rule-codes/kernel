extension Kernel.Folder {

    struct Reading {
        var platform: Platform
        var variable: (Swift.String) -> Swift.String?
        var account: () -> Swift.String?
        var known: (Known) -> Swift.String?
        var contents: (Swift.String) -> Swift.String?
    }
}
