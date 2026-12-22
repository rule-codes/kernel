internal import String

#if os(Windows)
    public import Windows_Kernel_Environment
#else
    public import POSIX_Kernel_Environment
#endif

extension Kernel {

    public enum Application: Sendable {}
}

extension Kernel.Application {

    public static var support: Swift.String {
        #if os(Windows)
            return read("APPDATA") ?? ""
        #elseif canImport(Darwin)
            return read("HOME").map { $0 + "/Library/Application Support" } ?? ""
        #else
            return read("XDG_DATA_HOME") ?? read("HOME").map { $0 + "/.local/share" } ?? ""
        #endif
    }

    private static func read(_ name: Swift.String) -> Swift.String? {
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
}
