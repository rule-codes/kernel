#if !os(Windows)

    import Kernel
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Requirements.Alignment Tests` {}

    extension `Kernel.File.Direct.Requirements.Alignment Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Requirements.Alignment Tests`.Test.Unit {
        @Test
        func `init with explicit values`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`512`,
                offset: .`4096`,
                length: .`512`
            )
            #expect(alignment.buffer.required == .`512`)
            #expect(alignment.offset.required == .`4096`)
            #expect(alignment.length.required == .`512`)
        }

        @Test
        func `init with uniform alignment`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            #expect(alignment.buffer.required == .`4096`)
            #expect(alignment.offset.required == .`4096`)
            #expect(alignment.length.required == .`4096`)
        }

        @Test
        func `bufferAlignment property`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(uniform: .`512`)
            #expect(alignment.buffer.required == .`512`)
        }

        @Test
        func `offsetAlignment property`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            #expect(alignment.offset.required == .`4096`)
        }

        @Test
        func `lengthMultiple property`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            #expect(alignment.length.required == .`4096`)
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment Tests`.Test.Unit {
        @Test
        func `buffer accessor exists`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let _ = alignment.buffer
        }

        @Test
        func `offset accessor exists`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let _ = alignment.offset
        }

        @Test
        func `length accessor exists`() {
            let alignment = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let _ = alignment.length
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment Tests`.Test.Unit {
        @Test
        func `Alignment is Sendable`() {
            let alignment: any Sendable = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            #expect(alignment is Kernel.File.Direct.Requirements.Alignment)
        }

        @Test
        func `Alignment is Equatable`() {
            let a = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let b = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let c = Kernel.File.Direct.Requirements.Alignment(uniform: .`512`)
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Requirements.Alignment Tests`.Test.`Edge Case` {
        @Test
        func `alignments with different buffer values are distinct`() {
            let a = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`512`,
                offset: .`4096`,
                length: .`4096`
            )
            let b = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`4096`,
                offset: .`4096`,
                length: .`4096`
            )
            #expect(a != b)
        }

        @Test
        func `alignments with different offset values are distinct`() {
            let a = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`4096`,
                offset: .`512`,
                length: .`4096`
            )
            let b = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`4096`,
                offset: .`4096`,
                length: .`4096`
            )
            #expect(a != b)
        }

        @Test
        func `alignments with different length values are distinct`() {
            let a = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`4096`,
                offset: .`4096`,
                length: .`512`
            )
            let b = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`4096`,
                offset: .`4096`,
                length: .`4096`
            )
            #expect(a != b)
        }

        @Test
        func `uniform alignment equals explicit with same values`() {
            let uniform = Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let explicit = Kernel.File.Direct.Requirements.Alignment(
                buffer: .`4096`,
                offset: .`4096`,
                length: .`4096`
            )
            #expect(uniform == explicit)
        }
    }

#endif
