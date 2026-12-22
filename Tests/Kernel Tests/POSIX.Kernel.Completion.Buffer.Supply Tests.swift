#if os(Linux)

    import Linux_Kernel
    import Testing

    @testable @_spi(Syscall) import Kernel_Completion

    @Suite(.enabled(if: Linux.Kernel.IO.Uring.isSupported)) struct `POSIX.Kernel.Completion.Buffer.Supply Tests` {
        @Test func `a supply reports what was asked for`() throws {
            let completion = try POSIX.Kernel.Completion.platform()
            let supply = try completion.provide(group: .init(11), count: 4, size: 64)
            let count = supply.count
            let size = supply.size
            #expect(count == 4)
            #expect(size == 64)
            _ = consume supply
            completion.close()
        }
    }

#endif
