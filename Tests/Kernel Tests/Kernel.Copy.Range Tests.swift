#if os(Linux)

    import Testing
    import Tagged
    import Kernel
    import Kernel_File

    extension POSIX.Kernel.Copy.Range {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension POSIX.Kernel.Copy.Range.Test {
        @Suite struct `Edge Case` {}
    }

    extension POSIX.Kernel.Copy.Range.Test.Unit {
        @Test
        func `Range namespace exists`() {

            _ = POSIX.Kernel.Copy.Range.self
        }

        @Test
        func `Range is an enum`() {
            let _: POSIX.Kernel.Copy.Range.Type = POSIX.Kernel.Copy.Range.self
        }

    }

#endif
