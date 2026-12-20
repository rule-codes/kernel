#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Capability Tests` {}

    extension `Kernel.File.Direct.Capability Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Capability Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Capability Tests`.Test.Unit {
        @Test
        func `directSupported case exists`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let capability = POSIX.Kernel.File.Direct.Capability.directSupported(alignment)
            if case .directSupported = capability {

            } else {
                Issue.record("Expected .directSupported case")
            }
        }

        @Test
        func `uncachedOnly case exists`() {
            let capability = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            if case .uncachedOnly = capability {

            } else {
                Issue.record("Expected .uncachedOnly case")
            }
        }

        @Test
        func `bufferedOnly case exists`() {
            let capability = POSIX.Kernel.File.Direct.Capability.bufferedOnly
            if case .bufferedOnly = capability {

            } else {
                Issue.record("Expected .bufferedOnly case")
            }
        }
    }

    extension `Kernel.File.Direct.Capability Tests`.Test.Unit {
        @Test
        func `direct.isSupported returns true for directSupported`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let capability = POSIX.Kernel.File.Direct.Capability.directSupported(alignment)
            #expect(capability.direct.isSupported == true)
        }

        @Test
        func `direct.isSupported returns false for uncachedOnly`() {
            let capability = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            #expect(capability.direct.isSupported == false)
        }

        @Test
        func `direct.isSupported returns false for bufferedOnly`() {
            let capability = POSIX.Kernel.File.Direct.Capability.bufferedOnly
            #expect(capability.direct.isSupported == false)
        }

        @Test
        func `bypass.isSupported returns true for directSupported`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let capability = POSIX.Kernel.File.Direct.Capability.directSupported(alignment)
            #expect(capability.bypass.isSupported == true)
        }

        @Test
        func `bypass.isSupported returns true for uncachedOnly`() {
            let capability = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            #expect(capability.bypass.isSupported == true)
        }

        @Test
        func `bypass.isSupported returns false for bufferedOnly`() {
            let capability = POSIX.Kernel.File.Direct.Capability.bufferedOnly
            #expect(capability.bypass.isSupported == false)
        }

        @Test
        func `alignment returns value for directSupported`() {
            let alignment = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let capability = POSIX.Kernel.File.Direct.Capability.directSupported(alignment)
            #expect(capability.alignment != nil)
            #expect(capability.alignment?.buffer.required == .`4096`)
        }

        @Test
        func `alignment returns nil for uncachedOnly`() {
            let capability = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            #expect(capability.alignment == nil)
        }

        @Test
        func `alignment returns nil for bufferedOnly`() {
            let capability = POSIX.Kernel.File.Direct.Capability.bufferedOnly
            #expect(capability.alignment == nil)
        }
    }

    extension `Kernel.File.Direct.Capability Tests`.Test.Unit {
        @Test
        func `Capability is Sendable`() {
            let capability: any Sendable = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            #expect(capability is POSIX.Kernel.File.Direct.Capability)
        }

        @Test
        func `Capability is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            let b = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            let c = POSIX.Kernel.File.Direct.Capability.bufferedOnly
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Capability Tests`.Test.`Edge Case` {
        @Test
        func `all simple cases are distinct`() {
            let uncached = POSIX.Kernel.File.Direct.Capability.uncachedOnly
            let buffered = POSIX.Kernel.File.Direct.Capability.bufferedOnly
            #expect(uncached != buffered)
        }

        @Test
        func `directSupported with different alignments are distinct`() {
            let align1 = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`512`)
            let align2 = POSIX.Kernel.File.Direct.Requirements.Alignment(uniform: .`4096`)
            let cap1 = POSIX.Kernel.File.Direct.Capability.directSupported(align1)
            let cap2 = POSIX.Kernel.File.Direct.Capability.directSupported(align2)
            #expect(cap1 != cap2)
        }
    }

#endif
