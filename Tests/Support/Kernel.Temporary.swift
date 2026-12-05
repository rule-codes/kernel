public import Kernel

#if canImport(Darwin)
    import Darwin
#elseif canImport(Glibc)
    import Glibc
#elseif canImport(Musl)
    import Musl
#elseif os(Windows)
    import String
    import WinSDK
#endif

extension Kernel {

    public enum Temporary {}
}

extension Kernel.Temporary {

    public static var directory: Swift.String {
        #if os(Windows)

            if let temp = Kernel.Environment.get("TEMP") {
                return unsafe temp.withUnsafePointer { Swift.String(decodingCString: $0, as: UTF16.self) }
            }
            if let tmp = Kernel.Environment.get("TMP") {
                return unsafe tmp.withUnsafePointer { Swift.String(decodingCString: $0, as: UTF16.self) }
            }
            return "C:\\Temp"
        #else
            if let tmpdir = unsafe Kernel.Environment.get("TMPDIR") {
                return unsafe tmpdir.withUnsafePointer { unsafe Swift.String(cString: $0) }
            }
            return "/tmp"
        #endif
    }

    @available(*, deprecated, renamed: "path(prefix:)")
    public static func filePath(prefix: Swift.String) -> Swift.String {
        path(prefix: prefix)
    }

    public static func path(prefix: Swift.String) -> Swift.String {
        #if os(Windows)
            let pid = Int(GetCurrentProcessId())
        #else
            let pid = Int(getpid())
        #endif
        let random = Int.random(in: 0..<Int.max)
        let name = "\(prefix)-\(pid)-\(random)"

        #if os(Windows)
            return directory + "\\" + name
        #else
            return directory + "/" + name
        #endif
    }
}

extension Kernel.Temporary {

    /// Removes the file at `path`, if there is one. A test's cleanup has nothing to report when it is already gone.
    public static func remove(_ path: Swift.String) {
        do throws(Path.String.Error<Kernel.File.Delete.Error>) {
            try Path.scope(path) { file throws(Kernel.File.Delete.Error) in
                try Kernel.File.Delete.delete(file)
            }
        } catch {
            // Already gone, or never made.
        }
    }
}

#if !os(Windows)
    extension Kernel.Temporary {

        /// Whether anything is at `path`, without following a final symbolic link.
        public static func exists(_ path: Swift.String) -> Bool {
            do throws(Path.String.Error<Kernel.File.Stats.Error>) {
                try Path.scope(path) { file throws(Kernel.File.Stats.Error) in
                    _ = try Kernel.File.Stats.lget(path: file)
                }
                return true
            } catch {
                return false
            }
        }
    }
#endif
