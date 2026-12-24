public import Cardinal
public import Path

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
    internal import Swift_Runtime_Shims
#endif

extension Memory.Allocation.Trace {

    public struct Frame: Sendable, Equatable {

        public let module: String

        public let symbol: String?

        public let function: String?

        public let offset: Cardinal

        public let file: Path?

        public let line: Cardinal?

        public init(module: String, symbol: String?, offset: Cardinal, file: Path? = nil, line: Cardinal? = nil) {
            self.module = module
            self.symbol = symbol
            self.function = symbol.map(Self.demangled)
            self.offset = offset
            self.file = file
            self.line = line
        }
    }
}

extension Memory.Allocation.Trace.Frame {

    private static func demangled(_ symbol: String) -> String {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
            let length = symbol.withCString { unsafe swift_demangled_name($0, nil, 0) }
            guard length > 0 else { return symbol }
            return String(unsafeUninitializedCapacity: length) { buffer in
                symbol.withCString { name in
                    unsafe buffer.withMemoryRebound(to: CChar.self) { characters in
                        unsafe min(swift_demangled_name(name, characters.baseAddress, characters.count), characters.count)
                    }
                }
            }
        #else
            return symbol
        #endif
    }
}

extension Memory.Allocation.Trace.Frame: CustomStringConvertible {

    public var description: String {
        function ?? "\(module.split(separator: "/").last ?? "?")+0x\(String(UInt(offset), radix: 16))"
    }
}
