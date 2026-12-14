#if !os(Windows)

    import Kernel_Test_Support
    import Testing
    @_spi(Syscall) import ISO_9945_Kernel_Socket

    @_spi(Syscall) @testable import Kernel

    extension Kernel.Event.Trigger {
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

    extension Kernel.Event.Trigger.Test {

        struct Sockets: ~Copyable {
            let near: Kernel.Descriptor
            let far: Kernel.Descriptor

            init() throws(ISO.`9945`.Kernel.Socket.Pair.Error) {
                let pair = try ISO.`9945`.Kernel.Socket.Pair.create()
                self.near = Kernel.Descriptor(_rawValue: pair.first)
                self.far = Kernel.Descriptor(_rawValue: pair.second)
            }
        }

        static func poll(
            _ source: borrowing Kernel.Event.Source,
            for id: Kernel.Event.ID,
            within milliseconds: Int64
        ) throws(Kernel.Event.Driver.Error) -> Kernel.Event.Interest? {
            let deadline = Clock.Continuous.Deadline.after(.milliseconds(milliseconds), from: Clock.Continuous.now)
            var events = [Kernel.Event](repeating: .empty, count: 8)
            let count = try source.poll(deadline: deadline, into: &events)
            var ready: Kernel.Event.Interest?
            for event in events.prefix(Int(clamping: count)) where event.id == id {
                ready = (ready ?? []).union(event.interest)
            }
            return ready
        }
    }

    extension Kernel.Event.Trigger.Test.Integration {

        @Test(arguments: [Kernel.Event.Trigger.oneShot, .edge])
        func `a descriptor that is ready when it is registered is reported at once`(
            trigger: Kernel.Event.Trigger
        ) throws {
            let sockets = try Kernel.Event.Trigger.Test.Sockets()
            let source = try Kernel.Event.Source.platform()

            Kernel.Event.Test.write(sockets.far)
            let watched = try Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: .read, trigger: trigger)

            let ready = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(ready == .read)

            source.close()
        }

        @Test(arguments: [Kernel.Event.Trigger.oneShot, .edge])
        func `an edge is reported once`(trigger: Kernel.Event.Trigger) throws {
            let sockets = try Kernel.Event.Trigger.Test.Sockets()
            let source = try Kernel.Event.Source.platform()

            let watched = try Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: .read, trigger: trigger)
            Kernel.Event.Test.write(sockets.far)

            let first = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(first == .read)

            let second = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(second == nil)

            source.close()
        }

        @Test
        func `one edge registration of read and write gives many reports and is never armed`() throws {
            let sockets = try Kernel.Event.Trigger.Test.Sockets()
            let source = try Kernel.Event.Source.platform()

            let watched = try Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: [.read, .write], trigger: .edge)

            let writable = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(writable?.contains(.write) == true)

            var reads = 0
            for _ in 0..<5 {
                Kernel.Event.Test.write(sockets.far)
                let ready = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
                if ready?.contains(.read) == true { reads += 1 }
                Kernel.Event.Test.drain(sockets.near)
            }
            #expect(reads == 5)

            let quiet = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(quiet == nil)

            source.close()
        }
    }

    extension Kernel.Event.Trigger.Test.Integration {

        @Test
        func `a lent registration reports edges and ends while its descriptor stays open`() throws {
            let sockets = try Kernel.Event.Trigger.Test.Sockets()
            let source = try Kernel.Event.Source.platform()

            let id = try source.register(lent: sockets.near, interest: [.read, .write])
            let writable = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(writable?.contains(.write) == true)

            Kernel.Event.Test.write(sockets.far)
            let readable = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
            #expect(readable?.contains(.read) == true)
            Kernel.Event.Test.drain(sockets.near)

            try source.deregister(id: id, lent: sockets.near)
            Kernel.Event.Test.write(sockets.far)
            let ended = try Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(ended == nil)

            let again = try source.register(lent: sockets.near, interest: .read)
            let ready = try Kernel.Event.Trigger.Test.poll(source, for: again, within: 2000)
            #expect(ready == .read)
            try source.deregister(id: again, lent: sockets.near)

            source.close()
        }
    }

#endif
