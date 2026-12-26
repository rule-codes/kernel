#if !os(Windows)

    import Kernel_Test_Support
    import Testing

    import ISO_9945_C_Library

    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Event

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

            init() throws(ISO.`9945`.Kernel.Socket.Error) {
                let pair = try ISO.`9945`.Kernel.Socket.Pair.create()
                self.near = pair.first
                self.far = pair.second
            }
        }

        static func poll(
            _ source: borrowing POSIX.Kernel.Event.Source,
            for id: POSIX.Kernel.Event.ID,
            within milliseconds: Int64
        ) throws(POSIX.Kernel.Event.Driver.Error) -> POSIX.Kernel.Event.Interest? {
            let deadline = Clock.Continuous.Deadline.after(.milliseconds(milliseconds), from: Clock.Continuous.now)
            var events = [POSIX.Kernel.Event](repeating: .empty, count: 8)
            let count = try POSIX.Kernel.Event.Test.poll(source, until: deadline, into: &events)
            var ready: POSIX.Kernel.Event.Interest?
            for event in events.prefix(Int(clamping: count)) where event.id == id {
                ready = (ready ?? []).union(event.interest)
            }
            return ready
        }
    }

    extension POSIX.Kernel.Event.Trigger.Test.Integration {

        @Test(arguments: [POSIX.Kernel.Event.Trigger.oneShot, .edge, .level])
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
        func `a level registration is reported for as long as data is left`() throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            let watched = try POSIX.Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: .read, trigger: .level)
            POSIX.Kernel.Event.Test.write(sockets.far)

            for _ in 0..<3 {
                let ready = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
                #expect(ready == .read)
            }

            POSIX.Kernel.Event.Test.drain(sockets.near)
            let quiet = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(quiet == nil)

            source.close()
        }

        @Test
        func `a modified level registration is still reported again`() throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            let watched = try POSIX.Kernel.Descriptor.Duplicate.duplicate(sockets.near)
            let id = try source.register(descriptor: watched, interest: .write, trigger: .level)
            try source.modify(id: id, interest: .read)
            POSIX.Kernel.Event.Test.write(sockets.far)

            for _ in 0..<2 {
                let ready = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
                #expect(ready == .read)
            }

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

        @Test
        func `a lent level registration is reported for as long as data is left and can be modified`() throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            let id = try source.register(lent: sockets.near, interest: [], trigger: .level)
            try source.modify(id: id, interest: .readable, lent: sockets.near)
            POSIX.Kernel.Event.Test.write(sockets.far)
            for _ in 0..<3 {
                let ready = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 2000)
                #expect(ready == .read)
            }

            try source.modify(id: id, interest: [], lent: sockets.near)
            let quiet = try POSIX.Kernel.Event.Trigger.Test.poll(source, for: id, within: 50)
            #expect(quiet == nil)

            #expect(throws: POSIX.Kernel.Event.Driver.Error.invalidDescriptor) {
                try source.modify(id: id, interest: .read)
            }
            try source.deregister(id: id, lent: sockets.near)
            source.close()
        }

        @Test
        func `a lent registration cannot be one shot`() throws {
            let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
            let source = try POSIX.Kernel.Event.Source.platform()

            #expect(throws: POSIX.Kernel.Event.Driver.Error.invalidDescriptor) {
                _ = try source.register(lent: sockets.near, interest: .read, trigger: .oneShot)
            }
            source.close()
        }

        #if os(Linux)
            @Test(arguments: [POSIX.Kernel.Event.Interest.readable, [.readable, .hangup], .hangup])
            func `the peer's stop is told only where it is asked for`(
                interest: POSIX.Kernel.Event.Interest
            ) throws {
                let sockets = try POSIX.Kernel.Event.Trigger.Test.Sockets()
                let source = try POSIX.Kernel.Event.Source.platform()
                let id = try source.register(lent: sockets.near, interest: interest, trigger: .level)
                #expect(shutdown(sockets.far._rawValue, Int32(SHUT_WR)) == 0)

                let deadline = Clock.Continuous.Deadline.after(.milliseconds(2000), from: Clock.Continuous.now)
                var events = [POSIX.Kernel.Event](repeating: .empty, count: 8)
                let count = try POSIX.Kernel.Event.Test.poll(source, until: deadline, into: &events)
                #expect(Int(clamping: count) == 1)
                #expect(events[0].interest.contains(.read) == interest.contains(.readable))
                #expect(events[0].flags.contains(.hangup(.read)) == interest.contains(.hangup))

                try source.deregister(id: id, lent: sockets.near)
                source.close()
            }
        #endif
    }

#endif
