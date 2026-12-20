#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Error.Operation Tests` {}

    extension `Kernel.File.Direct.Error.Operation Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Error.Operation Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Error.Operation Tests`.Test.Unit {
        @Test
        func `open case exists`() {
            let operation = POSIX.Kernel.File.Direct.Error.Operation.open
            if case .open = operation {

            } else {
                Issue.record("Expected .open case")
            }
        }

        @Test
        func `cache case exists`() {
            let operation = POSIX.Kernel.File.Direct.Error.Operation.cache(.set)
            if case .cache = operation {

            } else {
                Issue.record("Expected .cache case")
            }
        }

        @Test
        func `sector case exists`() {
            let operation = POSIX.Kernel.File.Direct.Error.Operation.sector(.getSize)
            if case .sector = operation {

            } else {
                Issue.record("Expected .sector case")
            }
        }

        @Test
        func `read case exists`() {
            let operation = POSIX.Kernel.File.Direct.Error.Operation.read
            if case .read = operation {

            } else {
                Issue.record("Expected .read case")
            }
        }

        @Test
        func `write case exists`() {
            let operation = POSIX.Kernel.File.Direct.Error.Operation.write
            if case .write = operation {

            } else {
                Issue.record("Expected .write case")
            }
        }
    }

    extension `Kernel.File.Direct.Error.Operation Tests`.Test.Unit {
        @Test
        func `Cache.set case exists`() {
            let cache = POSIX.Kernel.File.Direct.Error.Operation.Cache.set
            #expect(cache.rawValue == "set")
        }

        @Test
        func `Cache.clear case exists`() {
            let cache = POSIX.Kernel.File.Direct.Error.Operation.Cache.clear
            #expect(cache.rawValue == "clear")
        }

        @Test
        func `Sector.getSize case exists`() {
            let sector = POSIX.Kernel.File.Direct.Error.Operation.Sector.getSize
            #expect(sector.rawValue == "getSize")
        }
    }

    extension `Kernel.File.Direct.Error.Operation Tests`.Test.Unit {
        @Test
        func `Operation is Sendable`() {
            let operation: any Sendable = POSIX.Kernel.File.Direct.Error.Operation.open
            #expect(operation is POSIX.Kernel.File.Direct.Error.Operation)
        }

        @Test
        func `Operation is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Error.Operation.open
            let b = POSIX.Kernel.File.Direct.Error.Operation.open
            let c = POSIX.Kernel.File.Direct.Error.Operation.read
            #expect(a == b)
            #expect(a != c)
        }

        @Test
        func `Cache is Sendable`() {
            let cache: any Sendable = POSIX.Kernel.File.Direct.Error.Operation.Cache.set
            #expect(cache is POSIX.Kernel.File.Direct.Error.Operation.Cache)
        }

        @Test
        func `Cache is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Error.Operation.Cache.set
            let b = POSIX.Kernel.File.Direct.Error.Operation.Cache.set
            let c = POSIX.Kernel.File.Direct.Error.Operation.Cache.clear
            #expect(a == b)
            #expect(a != c)
        }

        @Test
        func `Sector is Sendable`() {
            let sector: any Sendable = POSIX.Kernel.File.Direct.Error.Operation.Sector.getSize
            #expect(sector is POSIX.Kernel.File.Direct.Error.Operation.Sector)
        }
    }

    extension `Kernel.File.Direct.Error.Operation Tests`.Test.`Edge Case` {
        @Test
        func `all simple operations are distinct`() {
            let open = POSIX.Kernel.File.Direct.Error.Operation.open
            let read = POSIX.Kernel.File.Direct.Error.Operation.read
            let write = POSIX.Kernel.File.Direct.Error.Operation.write
            #expect(open != read)
            #expect(read != write)
            #expect(open != write)
        }

        @Test
        func `cache operations with different types are distinct`() {
            let cacheSet = POSIX.Kernel.File.Direct.Error.Operation.cache(.set)
            let cacheClear = POSIX.Kernel.File.Direct.Error.Operation.cache(.clear)
            #expect(cacheSet != cacheClear)
        }
    }

#endif
