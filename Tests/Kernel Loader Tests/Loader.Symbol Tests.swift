#if Loader
    #if os(Windows)
        import Kernel_Loader
        import Testing

        extension Loader.Symbol {
            @Suite struct Lookup {
                @Suite struct Unit {
                    @Test func `lookup on Windows of a name the executable does not export throws`() {
                        #expect(throws: Loader.Error.self) {
                            _ = try "kernel_loader_tests_no_such_export".withCString { name throws(Loader.Error) in
                                try unsafe Loader.Symbol.lookup(name: name, in: .default)
                            }
                        }
                    }
                }
            }
        }
    #endif
#endif
