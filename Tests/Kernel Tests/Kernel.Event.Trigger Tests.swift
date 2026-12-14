#if !os(Windows)

    import Kernel_Test_Support
    import Testing
    @_spi(Syscall) import ISO_9945_Kernel_Socket

    @_spi(Syscall) @testable import Kernel

    extension POSIX.Kernel.Event.Trigger {
        @Suite(
            .serialized,
            .disabled(
                if: Toolchain.hasTaggedMetadataSIGSEGV,

            )
        )
        struct Test {
            @Suite struct Integration {}
        }
    }

    extension POSIX.Kernel.Event.Trigger.Test {

        struct Sockets: ~Copyable {
            let near: POSIX.Kernel.Descriptor
            let far: POSIX.Kernel.Descriptor

            init() throws(ISO.`9945`.Kernel.Socket.Pair.Error) {
                let pair = try ISO.`9945`.Kernel.Socket.Pair.create()
                self.near = POSIX.Kernel.Descriptor(_rawValue: pair.first)
                self.far = POSIX.Kernel.Descriptor(_rawValue: pair.second)
            }
        }

        static func poll(
            _ source: borrowing POSIX.Kernel.Event.Source,
            for id: POSIX.Kernel.Event.ID,
            within milliseconds: Int64
        ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Interest? {
            let deadline = Clock.Continuous.Deadline.after(.milliseconds(milliseconds), from: Clock.Continuous.now)
            var events = [POSIX.Kernel.Event](repeating: .empty, count: 8)
            let count = try source.poll(deadline: deadline, into: &events)
            var ready: POSIX.Kernel.Event.Interest?
            for event in events.prefix(Int(clamping: count)) where event.id == id {
                ready = (ready ?? []).union(event.interest)
            }
            return ready
        }
    }

    extension POSIX.Kernel.Event.Trigger.Test.Integration {

        @Test(arguments: [POSIX.Kernel.Event.Trigger.oneShot, .edge])
        func `a descriptor that is ready when it is registered is reported at once`(
            trigger: POSIX.Kernel.Event.Trigger
        ) throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            POSIX.Kernel.Event.Test.write(sockets.far)
            let watched = try POSIX.Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: .read, trigger: trigger)

            let ready = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(ready == .read)

            source.close()
        }

        @Test(arguments: [POSIX.Kernel.Event.Trigger.oneShot, .edge])
        func `an edge is reported once`(trigger: POSIX.Kernel.Event.Trigger) throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            let watched = try POSIX.Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: .read, trigger: trigger)
            POSIX.Kernel.Event.Test.write(sockets.far)

            let first = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(first == .read)

            let second = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(second == nil)

            source.close()
        }

        @Test
        func `one edge registration of read and write gives many reports and is never armed`() throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            let watched = try POSIX.Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: [.read, .write], trigger: .edge)

            let writable = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(writable?.contains(.write) == true)

            var reads = 0
            for _ in 0..<5 {
                POSIX.Kernel.Event.Test.write(sockets.far)
                let ready = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
                if ready?.contains(.read) == true { reads += 1 }
                POSIX.Kernel.Event.Test.drain(sockets.near)
            }
            #expect(reads == 5)

            let quiet = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(quiet == nil)

            source.close()
        }
    }

    extension POSIX.Kernel.Event.Trigger.Test.Integration {

        @Test
        func `a lent registration reports edges and ends while its descriptor stays open`() throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            let id = try source.register(lent: sockets.near, interest: [.read, .write])
            let writable = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(writable?.contains(.write) == true)

            POSIX.Kernel.Event.Test.write(sockets.far)
            let readable = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(readable?.contains(.read) == true)
            POSIX.Kernel.Event.Test.drain(sockets.near)

            try source.deregister(id: id, lent: sockets.near)
            POSIX.Kernel.Event.Test.write(sockets.far)
            let ended = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(ended == nil)

            let again = try source.register(lent: sockets.near, interest: .read)
            let ready = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: again, within: 2000)
            #expect(ready == .read)
            try source.deregister(id: again, lent: sockets.near)

            source.close()
        }
    }

#endif
