#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Requirements.Alignment.Buffer Tests` {}

    extension `Kernel.File.Direct.Requirements.Alignment.Buffer Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Buffer Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Buffer Tests`.Test.Unit {
        @Test
        func `Buffer type exists`() {
            let _: POSIX.Kernel.File.Direct.Requirements.Alignment.Buffer.Type =
                POSIX.Kernel.File.Direct.Requirements.Alignment.Buffer.self
        }

        @Test
        func `isAligned method exists`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let buffer = alignment.buffer
            let bytes = [UInt8](repeating: 0, count: 4096)
            bytes.withUnsafeBytes { pointer in
                _ = unsafe buffer.isAligned(Memory.Address(pointer.baseAddress!))
            }
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Buffer Tests`.Test.Unit {
        @Test
        func `Buffer is Sendable`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let buffer: any Sendable = alignment.buffer
            #expect(buffer is POSIX.Kernel.File.Direct.Requirements.Alignment.Buffer)
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment.Buffer Tests`.Test.`Edge Case` {
        @Test
        func `buffer accessor returns consistent value`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let buffer1 = alignment.buffer
            let buffer2 = alignment.buffer

            let bytes = [UInt8](repeating: 0, count: 4096)
            bytes.withUnsafeBytes { pointer in
                let addr = unsafe Memory.Address(pointer.baseAddress!)
                let result1 = buffer1.isAligned(addr)
                let result2 = buffer2.isAligned(addr)
                #expect(result1 == result2)
            }
        }
    }

#endif
