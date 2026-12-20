#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Testing

    @testable @_spi(Syscall) import Kernel
    @testable @_spi(Syscall) import Kernel_Event

    enum `Kernel.Process.Descriptor Tests` {}

    extension `Kernel.Process.Descriptor Tests` {
        @Suite struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Process.Descriptor Tests`.Test.Unit {

        @Test
        func `create for the current process gives a valid descriptor`() throws {
            let process = try POSIX.Kernel.Process.Descriptor.create(pid: .current)
            let descriptor = POSIX.Kernel.Descriptor(consume process)
            let raw = descriptor._rawValue
            #expect(raw >= 0)
        }

        @Test
        func `create for the current process closes without error`() throws {
            let process = try POSIX.Kernel.Process.Descriptor.create(pid: .current)
            process.close()
        }
    }

#endif
