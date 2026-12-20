#if !os(Windows)

    import Kernel
    import Kernel_File
    import Kernel_Test_Support
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Requirements.Alignment.Offset Tests` {}

    extension `Kernel.File.Direct.Requirements.Alignment.Offset Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Offset Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Offset Tests`.Test.Unit {
        @Test
        func `Offset type exists`() {
            let _: POSIX.Kernel.File.Direct.Requirements.Alignment.Offset.Type =
                POSIX.Kernel.File.Direct.Requirements.Alignment.Offset.self
        }

        @Test
        func `isAligned method exists`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let offset = alignment.offset
            _ = offset.isAligned(0)
        }

        @Test
        func `isAligned returns true for aligned offset`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let offset = alignment.offset
            #expect(offset.isAligned(0) == true)
            #expect(offset.isAligned(4096) == true)
            #expect(offset.isAligned(8192) == true)
        }

        @Test
        func `isAligned returns false for unaligned offset`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let offset = alignment.offset
            #expect(offset.isAligned(1) == false)
            #expect(offset.isAligned(100) == false)
            #expect(offset.isAligned(4097) == false)
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Offset Tests`.Test.Unit {
        @Test
        func `Offset is Sendable`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let offset: any Sendable = alignment.offset
            #expect(offset is POSIX.Kernel.File.Direct.Requirements.Alignment.Offset)
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Offset Tests`.Test.`Edge Case` {
        @Test
        func `offset accessor returns consistent value`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let offset1 = alignment.offset
            let offset2 = alignment.offset
            #expect(offset1.isAligned(4096) == offset2.isAligned(4096))
        }

        @Test
        func `zero offset is always aligned`() {
            let alignments: [Memory.Alignment] = [.`512`, .`1024`, .`4096`, .`8192`]
            for value in alignments {
                let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: value)
                #expect(alignment.offset.isAligned(0) == true)
            }
        }
    }

#endif
