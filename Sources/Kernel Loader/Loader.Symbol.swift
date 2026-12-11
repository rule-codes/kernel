#if Loader
    #if os(Windows)

        import Loader_Vocabulary
        extension Loader.Symbol {

            @inlinable
            // swift-linter:disable:next unsafe pointer in public signature
            // REASON: a symbol's address is a pointer by nature; this Windows stub keeps the POSIX Loader signature.
            public static func lookup(
                name: UnsafePointer<CChar>,
                in scope: Scope
            ) throws(Loader.Error) -> UnsafeRawPointer {
                throw .symbol(
                    Loader.Message(ascii: "Loader.Symbol.lookup is not supported on Windows")
                )
            }
        }
    #endif
#endif
