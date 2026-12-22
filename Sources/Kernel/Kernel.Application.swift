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
        support(reading: read)
    }

    static func support(reading variable: (Swift.String) -> Swift.String?) -> Swift.String {
        #if os(Windows)
            if let data = variable("APPDATA") { return data }
        #elseif canImport(Darwin)
            if let home = variable("HOME") { return home + "/Library/Application Support" }
        #else
            if let data = variable("XDG_DATA_HOME") { return data }
            if let home = variable("HOME") { return home + "/.local/share" }
        #endif
        return ""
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
