#if !os(Windows)

    import Memory
    import Memory_Allocation
    import Testing

    @_spi(Syscall) @testable import Kernel_Completion

    @Suite struct `POSIX.Kernel.Completion.Driver Tests` {
        @Test func `a driver without buffers refuses to register or provide them`() throws {
            let driver = POSIX.Kernel.Completion.Driver(
                submit: { _, _ in },
                flush: { .zero },
                drain: { _ in .zero },
                wait: { _, _ throws(POSIX.Kernel.Completion.Error) in throw .unsupportedPlatform },
                close: {}
            )
            var byte: UInt8 = 0
            withUnsafeMutablePointer(to: &byte) { pointer in
                let address = unsafe Memory.Address(UnsafeRawPointer(pointer))
                #expect(throws: POSIX.Kernel.Completion.Error.unsupportedPlatform) {
                    try driver._register(address, 1, 1)
                }
            }
            #expect(throws: POSIX.Kernel.Completion.Error.unsupportedPlatform) {
                _ = try driver._provide(.init(1), 1, 1)
            }
            driver._unregister(
                try Memory.Allocator<Memory.Heap>.Pool(
                    carving: Memory.Heap(byteCount: Memory.Address.Count(UInt(64)), alignment: .`16`),
                    slotSize: Memory.Address.Count(UInt(16)),
                    slotAlignment: .`8`
                )
            )
            #expect(driver._entries() == 0)
            #expect(driver._overflowCount() == .zero)
        }
    }

#endif
