#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.Copy Tests` {}

    extension `Kernel.Copy Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Copy Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.Copy Tests`.Test.Unit {
        @Test
        func `Copy namespace exists`() {

            _ = POSIX.Kernel.Copy.self
        }

        @Test
        func `Copy is an enum`() {
            let _: POSIX.Kernel.Copy.Type = POSIX.Kernel.Copy.self
        }

        @Test
        func `Copy is Sendable`() {
            let _: any Sendable.Type = POSIX.Kernel.Copy.self
        }
    }

    extension `Kernel.Copy Tests`.Test.Unit {
        @Test
        func `Copy.Error type exists`() {
            let _: POSIX.Kernel.Copy.Error.Type = POSIX.Kernel.Copy.Error.self
        }

        #if os(Linux) || canImport(Darwin)
            @Test
            func `Copy.Clone namespace exists`() {
                let _: POSIX.Kernel.Copy.Clone.Type = POSIX.Kernel.Copy.Clone.self
            }
        #endif

        #if os(Linux)
            @Test
            func `Copy.Range namespace exists on Linux`() {
                let _: POSIX.Kernel.Copy.Range.Type = POSIX.Kernel.Copy.Range.self
            }
        #endif
    }

#endif
