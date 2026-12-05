#if os(Linux)

    import Testing
    import Tagged
    import Kernel

    extension Kernel.Copy.Range {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension Kernel.Copy.Range.Test {
        @Suite struct `Edge Case` {}
    }

    extension Kernel.Copy.Range.Test.Unit {
        @Test
        func `Range namespace exists`() {

            _ = Kernel.Copy.Range.self
        }

        @Test
        func `Range is an enum`() {
            let _: Kernel.Copy.Range.Type = Kernel.Copy.Range.self
        }

    }

#endif
