#if !os(Windows)

    @_spi(Syscall) import Error
    import Kernel_Test_Support
    @_spi(Syscall) import Path
    import Tagged
    import Testing

    @testable @_spi(Syscall) import Kernel
    @testable @_spi(Syscall) import Kernel_Event

    enum `Kernel.Event.ID Tests` {}

    extension `Kernel.Event.ID Tests` {
        @Suite struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Event.ID Tests`.Test.Unit {

        @Test
        func `ID can be created from UInt literal`() {
            let id: POSIX.Kernel.Event.ID = 42
            #expect(id == 42)
        }

        @Test
        func `ID zero is valid`() {
            let id: POSIX.Kernel.Event.ID = 0
            #expect(id == 0)
        }

        @Test
        func `ID max value`() {
            let id = POSIX.Kernel.Event.ID(_unchecked: UInt.max)
            #expect(id.underlying == UInt.max)
        }

        @Test
        func `ID from descriptor reflects the fd raw value`() throws {

            let pipe = try POSIX.Kernel.Pipe.pipe()
            let id = POSIX.Kernel.Event.ID.descriptor(pipe.read._rawValue)
            #expect(id.underlying == UInt(bitPattern: Int(pipe.read._rawValue)))
        }

        @Test
        func `Round-trip from descriptor through ID is symmetric`() throws {

            let pipe = try POSIX.Kernel.Pipe.pipe()
            let originalRaw = pipe.read._rawValue
            let id = POSIX.Kernel.Event.ID.descriptor(pipe.read._rawValue)
            #expect(id.underlying <= UInt(Int32.max))
            #expect(Int32(id.underlying) == originalRaw)
        }

        @Test
        func `ID is Equatable`() {
            let a: POSIX.Kernel.Event.ID = 42
            let b: POSIX.Kernel.Event.ID = 42
            let c: POSIX.Kernel.Event.ID = 43
            #expect(a == b)
            #expect(a != c)
        }

        @Test
        func `ID is Hashable`() {
            var set = Set<POSIX.Kernel.Event.ID>()
            set.insert(POSIX.Kernel.Event.ID(_unchecked: 1))
            set.insert(POSIX.Kernel.Event.ID(_unchecked: 2))
            set.insert(POSIX.Kernel.Event.ID(_unchecked: 1))
            #expect(set.count == 2)
        }

        @Test
        func `ID is Sendable`() {
            let id: POSIX.Kernel.Event.ID = 42
            let sendable: any Sendable = id
            #expect(sendable is POSIX.Kernel.Event.ID)
        }

        @Test
        func `ID is Comparable`() {
            let a: POSIX.Kernel.Event.ID = 10
            let b: POSIX.Kernel.Event.ID = 20
            #expect(a < b)
            #expect(b > a)
        }
    }

#endif
