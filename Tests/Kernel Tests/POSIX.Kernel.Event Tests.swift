#if !os(Windows)

    import Kernel
    import Kernel_Event
    import Testing

    @Suite struct `POSIX.Kernel.Event Tests` {

        @Test
        func `an interest names each of its options`() {
            #expect(POSIX.Kernel.Event.Interest([]).description == "none")
            #expect(POSIX.Kernel.Event.Interest.read.description == "read")
            #expect(POSIX.Kernel.Event.Interest([.read, .write, .timer]).description == "read|write|timer")
        }

        @Test
        func `options name each of their members`() {
            #expect(POSIX.Kernel.Event.Options([]).description == "none")
            #expect(POSIX.Kernel.Event.Options([.error, .hangup]).description == "error|hangup")
        }

        @Test
        func `an event names its flags only when it has any`() {
            #expect(POSIX.Kernel.Event(id: 7, interest: [.read, .write]).description == "Event(id: 7, interest: read|write)")
            #expect(
                POSIX.Kernel.Event(id: 7, interest: [], flags: [.error, .hangup]).description
                    == "Event(id: 7, interest: none, flags: error|hangup)"
            )
        }
    }

#endif
