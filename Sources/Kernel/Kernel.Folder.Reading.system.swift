internal import Path
internal import String

#if os(Windows)
    internal import Windows_Kernel_Environment
#else
    internal import POSIX_Kernel_Environment
    internal import POSIX_Kernel_File
    internal import POSIX_Kernel_Identity
#endif

extension Kernel.Folder.Reading {

    static var system: Self {
        Self(
            platform: .current,
            variable: environment,
            account: databaseHome,
            known: knownFolder,
            contents: file
        )
    }

    private static func environment(_ name: Swift.String) -> Swift.String? {
        #if os(Windows)
            guard let value = Kernel.Environment.get(name) else { return nil }
            return unsafe value.withUnsafePointer { unsafe Swift.String(decodingCString: $0, as: UTF16.self) }
        #else
            name.withCString(encodedAs: UTF8.self) { name in
                unsafe Kernel.Environment.get(
                    name,
                    bytes: { value in
                        value.withUnsafeBufferPointer { unsafe Swift.String(decoding: $0, as: UTF8.self) }
                    }
                )
            }
        #endif
    }

    private static func databaseHome() -> Swift.String? {
        #if os(Windows)
            return nil
        #else
            return home { () throws(ISO.`9945`.Kernel.User.Database.Error) in
                try POSIX.Kernel.User.Database.find(uid: POSIX.Kernel.User.Real.id())?.home
            }
        #endif
    }

    static func home<Failure: Swift.Error>(from database: () throws(Failure) -> Swift.String?) -> Swift.String? {
        do throws(Failure) {
            return try database()
        } catch {
            return nil
        }
    }

    private static func knownFolder(_ folder: Kernel.Folder.Known) -> Swift.String? {
        #if os(Windows)
            let known: Microsoft.Windows32.Kernel.Environment.Folder =
                switch folder {
                case .profile: .profile
                case .roaming: .roaming
                case .local: .local
                case .documents: .documents
                case .downloads: .downloads
                case .desktop: .desktop
                }
            return known.path?.string
        #else
            return nil
        #endif
    }

    private static func file(_ location: Swift.String) -> Swift.String? {
        #if os(Windows)
            return nil
        #else
            do {
                return try Path.scope(location) { path throws(POSIX.Kernel.File.Open.Error) in
                    let descriptor = try POSIX.Kernel.File.Open.open(path: path, mode: .read, permissions: 0, options: [])
                    var bytes: [Swift.UInt8] = []
                    bytes.reserveCapacity(4096)
                    var buffer = [Swift.UInt8](repeating: 0, count: 4096)
                    while true {
                        let count = buffer.withUnsafeMutableBytes { buffer -> Swift.Int in
                            do {
                                return try unsafe Swift.Int(clamping: POSIX.Kernel.IO.Read.read(descriptor, into: buffer))
                            } catch {
                                return -1
                            }
                        }
                        if count < 0 { return Swift.String?.none }
                        if count == 0 { return Swift.String(decoding: bytes, as: UTF8.self) }
                        bytes.append(contentsOf: buffer.prefix(count))
                    }
                }
            } catch {
                return nil
            }
        #endif
    }
}
