#if !os(Windows)

    import Kernel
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

            _ = Kernel.Copy.self
        }

        @Test
        func `Copy is an enum`() {
            let _: Kernel.Copy.Type = Kernel.Copy.self
        }

        @Test
        func `Copy is Sendable`() {
            let _: any Sendable.Type = Kernel.Copy.self
        }
    }

    extension `Kernel.Copy Tests`.Test.Unit {
        @Test
        func `Copy.Error type exists`() {
            let _: Kernel.Copy.Error.Type = Kernel.Copy.Error.self
        }

        #if os(Linux) || canImport(Darwin)
            @Test
            func `Copy.Clone namespace exists`() {
                let _: Kernel.Copy.Clone.Type = Kernel.Copy.Clone.self
            }
        #endif

        #if os(Linux)
            @Test
            func `Copy.Range namespace exists on Linux`() {
                let _: Kernel.Copy.Range.Type = Kernel.Copy.Range.self
            }
        #endif
    }

#endif
