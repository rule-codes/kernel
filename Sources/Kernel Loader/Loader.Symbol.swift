#if Loader
    #if os(Windows)

        public import Loader
        public import Microsoft_Windows_32_Loader

        extension Loader.Symbol {

            @inlinable
            @unsafe
            public static func lookup(
                name: UnsafePointer<CChar>,
                in scope: Scope
            ) throws(Loader.Error) -> UnsafeRawPointer {
                try unsafe Microsoft.Windows32.Loader.Symbol.lookup(name: Swift.String(cString: name), in: scope)
            }
        }
    #endif
#endif
