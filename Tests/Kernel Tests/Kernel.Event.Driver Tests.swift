#if !os(Windows)

    import Kernel_Test_Support
    import Testing

    @_spi(Syscall) @testable import Kernel
    @_spi(Syscall) @testable import Kernel_Event

    extension POSIX.Kernel.Event.Driver {
        @Suite(
            .disabled(
                if: Toolchain.hasTaggedMetadataSIGSEGV,

            )
        )
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension POSIX.Kernel.Event.Driver.Test.Unit {

        @Test
        func `sequential arms for different interests merge into combined mask`() throws {
            var armInterests: [POSIX.Kernel.Event.Interest] = []

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, interest in armInterests.append(interest) },
                poll: { _, _ in 0 },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, [.read, .write], .oneShot)

            try driver._arm(id, .read)
            #expect(armInterests.count == 1)
            #expect(armInterests[0] == .read)

            try driver._arm(id, .write)
            #expect(armInterests.count == 2)
            #expect(armInterests[1] == [.read, .write])

            driver._close()
        }

        @Test
        func `arming same interest twice is idempotent`() throws {
            var armInterests: [POSIX.Kernel.Event.Interest] = []

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, interest in armInterests.append(interest) },
                poll: { _, _ in 0 },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .oneShot)

            try driver._arm(id, .read)
            try driver._arm(id, .read)

            #expect(armInterests.count == 2)
            #expect(armInterests[0] == .read)
            #expect(armInterests[1] == .read)

            driver._close()
        }
    }

    extension POSIX.Kernel.Event.Driver.Test.Unit {

        @Test
        func `poll re-arms for residual interest after partial delivery`() throws {
            var armInterests: [POSIX.Kernel.Event.Interest] = []
            var registeredID = POSIX.Kernel.Event.ID(_unchecked: 0)
            var shouldDeliver = false

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, id, _, _ in registeredID = id },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, interest in armInterests.append(interest) },
                poll: { _, output in
                    guard shouldDeliver else { return 0 }
                    shouldDeliver = false
                    output[0] = POSIX.Kernel.Event(id: registeredID, interest: .read)
                    return 1
                },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, [.read, .write], .oneShot)

            try driver._arm(id, .read)
            try driver._arm(id, .write)
            armInterests.removeAll()

            shouldDeliver = true
            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 8)
            let count = try driver._poll(nil, &buffer)

            #expect(count == 1)
            #expect(buffer[0].interest == .read)
            #expect(armInterests.count == 1)
            #expect(armInterests[0] == .write)

            driver._close()
        }

        @Test
        func `poll reads no further than its buffer when a driver reports more`() throws {
            var registeredID = POSIX.Kernel.Event.ID(_unchecked: 0)
            var reported = 0
            let driver = POSIX.Kernel.Event.Driver(
                add: { _, id, _, _ in registeredID = id },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, _ in },
                poll: { _, output in
                    for index in output.indices { output[index] = POSIX.Kernel.Event(id: registeredID, interest: .read) }
                    return reported
                },
                close: {}
            )
            _ = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .edge)

            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 2)
            var counts: [Int] = []
            for report in [3, 2, 1, 0, -1] {
                reported = report
                counts.append(try driver._poll(nil, &buffer))
            }
            #expect(counts == [2, 2, 1, 0, 0])
            driver._close()
        }

        @Test
        func `poll does not re-arm when all interests are delivered`() throws {
            var armCallCount = 0
            var registeredID = POSIX.Kernel.Event.ID(_unchecked: 0)
            var shouldDeliver = false

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, id, _, _ in registeredID = id },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, _ in armCallCount += 1 },
                poll: { _, output in
                    guard shouldDeliver else { return 0 }
                    shouldDeliver = false
                    output[0] = POSIX.Kernel.Event(id: registeredID, interest: [.read, .write])
                    return 1
                },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, [.read, .write], .oneShot)

            try driver._arm(id, .read)
            try driver._arm(id, .write)
            armCallCount = 0

            shouldDeliver = true
            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 8)
            _ = try driver._poll(nil, &buffer)

            #expect(armCallCount == 0)

            driver._close()
        }

        @Test
        func `single interest has no residual after delivery`() throws {
            var armInterests: [POSIX.Kernel.Event.Interest] = []
            var registeredID = POSIX.Kernel.Event.ID(_unchecked: 0)
            var shouldDeliver = false

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, id, _, _ in registeredID = id },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, interest in armInterests.append(interest) },
                poll: { _, output in
                    guard shouldDeliver else { return 0 }
                    shouldDeliver = false
                    output[0] = POSIX.Kernel.Event(id: registeredID, interest: .read)
                    return 1
                },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .oneShot)

            try driver._arm(id, .read)
            armInterests.removeAll()

            shouldDeliver = true
            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 8)
            _ = try driver._poll(nil, &buffer)

            #expect(armInterests.isEmpty)

            driver._close()
        }

        @Test
        func `delivery resets armed interest — subsequent arm starts fresh`() throws {
            var armInterests: [POSIX.Kernel.Event.Interest] = []
            var registeredID = POSIX.Kernel.Event.ID(_unchecked: 0)
            var shouldDeliver = false

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, id, _, _ in registeredID = id },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, interest in armInterests.append(interest) },
                poll: { _, output in
                    guard shouldDeliver else { return 0 }
                    shouldDeliver = false
                    output[0] = POSIX.Kernel.Event(id: registeredID, interest: [.read, .write])
                    return 1
                },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, [.read, .write], .oneShot)

            try driver._arm(id, .read)
            try driver._arm(id, .write)

            shouldDeliver = true
            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 8)
            _ = try driver._poll(nil, &buffer)

            armInterests.removeAll()

            try driver._arm(id, .read)

            #expect(armInterests.count == 1)
            #expect(armInterests[0] == .read)

            driver._close()
        }
    }

    extension POSIX.Kernel.Event.Driver.Test.Unit {

        @Test
        func `an edge registration is added once and never armed again`() throws {
            var adds: [POSIX.Kernel.Event.Trigger] = []
            var otherCalls = 0
            var registeredID = POSIX.Kernel.Event.ID(_unchecked: 0)
            var deliveries = 0

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, id, _, trigger in
                    registeredID = id
                    adds.append(trigger)
                },
                modify: { _, _, _, _, _ in otherCalls += 1 },
                remove: { _, _, _ in },
                arm: { _, _, _ in otherCalls += 1 },
                poll: { _, output in
                    guard deliveries > 0 else { return 0 }
                    deliveries -= 1
                    output[0] = POSIX.Kernel.Event(id: registeredID, interest: .read)
                    return 1
                },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, [.read, .write], .edge)
            try driver._arm(id, .read)

            deliveries = 3
            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 8)
            var reports = 0
            for _ in 0..<3 {
                reports += try driver._poll(nil, &buffer)
            }

            #expect(adds == [.edge])
            #expect(reports == 3)
            #expect(otherCalls == 0)

            driver._close()
        }

        @Test
        func `a modified edge registration keeps its trigger`() throws {
            var triggers: [POSIX.Kernel.Event.Trigger] = []

            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, trigger in triggers.append(trigger) },
                remove: { _, _, _ in },
                arm: { _, _, _ in },
                poll: { _, _ in 0 },
                close: {}
            )

            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .edge)
            try driver._modify(id, [.read, .write])

            #expect(triggers == [.edge])

            driver._close()
        }
    }

    extension POSIX.Kernel.Event.Driver.Test.Unit {

        @Test
        func `a lent registration uses the caller's descriptor and is removed with it`() throws {
            let pipe = try POSIX.Kernel.Pipe.pipe()
            var added: [Int32] = []
            var removed: [Int32] = []
            var triggers: [POSIX.Kernel.Event.Trigger] = []
            var arms = 0

            let driver = POSIX.Kernel.Event.Driver(
                add: { fd, _, _, trigger in
                    added.append(fd._rawValue)
                    triggers.append(trigger)
                },
                modify: { _, _, _, _, _ in },
                remove: { fd, _, _ in removed.append(fd._rawValue) },
                arm: { _, _, _ in arms += 1 },
                poll: { _, _ in 0 },
                close: {}
            )

            let id = try driver._attach(pipe.read, [.read, .write])
            try driver._arm(id, .read)
            #expect(throws: POSIX.Kernel.Event.Driver.Error.invalidDescriptor) {
                try driver._deregister(id)
            }
            try driver._detach(id, pipe.read)

            #expect(added == [pipe.read._rawValue])
            #expect(triggers == [.edge])
            #expect(arms == 0)
            #expect(removed == [pipe.read._rawValue])

            driver._close()
        }
    }

    extension POSIX.Kernel.Event.Driver.Test.Unit {

        static func refusing(
            _ refused: Swift.Set<Swift.String>,
            poll: @escaping (inout [POSIX.Kernel.Event]) -> Int = { _ in 0 }
        ) -> POSIX.Kernel.Event.Driver {
            func check(_ name: Swift.String) throws(POSIX.Kernel.Event.Driver.Error) {
                if refused.contains(name) { throw .platform(.EPERM) }
            }
            return POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ throws(POSIX.Kernel.Event.Driver.Error) in try check("add") },
                modify: { _, _, _, _, _ throws(POSIX.Kernel.Event.Driver.Error) in try check("modify") },
                remove: { _, _, _ throws(POSIX.Kernel.Event.Driver.Error) in try check("remove") },
                arm: { _, _, _ throws(POSIX.Kernel.Event.Driver.Error) in try check("arm") },
                poll: { _, output throws(POSIX.Kernel.Event.Driver.Error) in poll(&output) },
                close: {},
                timer: POSIX.Kernel.Event.Driver.Timer(
                    add: { _ throws(POSIX.Kernel.Event.Driver.Error) in try check("timer add") },
                    arm: { _, _ throws(POSIX.Kernel.Event.Driver.Error) in try check("timer arm") },
                    disarm: { _ throws(POSIX.Kernel.Event.Driver.Error) in try check("timer disarm") },
                    remove: { _ throws(POSIX.Kernel.Event.Driver.Error) in try check("timer remove") }
                )
            )
        }

        @Test
        func `an id that was never given is not registered, and ending it does nothing`() throws {
            let driver = Self.refusing(["modify", "remove", "arm", "timer remove"])
            let id = POSIX.Kernel.Event.ID(_unchecked: 99)
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) { try driver._modify(id, .read) }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) {
                try driver._modify(id, .read, lent: POSIX.Kernel.Descriptor.invalid)
            }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) { try driver._arm(id, .read) }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) { try driver._schedule(id, nil) }
            try driver._deregister(id)
            try driver._detach(id, POSIX.Kernel.Descriptor.invalid)
            driver._close()
        }

        @Test
        func `a registration the driver refuses is not kept`() throws {
            let driver = Self.refusing(["add", "timer add"])
            #expect(throws: POSIX.Kernel.Event.Driver.Error.platform(.EPERM)) {
                _ = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .edge)
            }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.platform(.EPERM)) {
                _ = try driver._attach(POSIX.Kernel.Descriptor.invalid, .read)
            }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.platform(.EPERM)) { _ = try driver._timer() }
            for id in 1...3 {
                #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) {
                    try driver._modify(.init(_unchecked: UInt(id)), .read)
                }
            }
            driver._close()
        }

        @Test
        func `a registration survives a change the driver refuses`() throws {
            let driver = Self.refusing(["modify", "arm"])
            let owned = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .oneShot)
            let lent = try driver._attach(POSIX.Kernel.Descriptor.invalid, .read)
            for _ in 0..<2 {
                #expect(throws: POSIX.Kernel.Event.Driver.Error.platform(.EPERM)) { try driver._modify(owned, .write) }
                #expect(throws: POSIX.Kernel.Event.Driver.Error.platform(.EPERM)) { try driver._arm(owned, .write) }
                #expect(throws: POSIX.Kernel.Event.Driver.Error.platform(.EPERM)) {
                    try driver._modify(lent, .write, lent: POSIX.Kernel.Descriptor.invalid)
                }
            }
            driver._close()
        }

        @Test
        func `an owned registration is not changed as a lent one, nor a lent one as an owned one`() throws {
            let driver = Self.refusing([])
            let owned = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .edge)
            let lent = try driver._attach(POSIX.Kernel.Descriptor.invalid, .read)
            #expect(throws: POSIX.Kernel.Event.Driver.Error.invalidDescriptor) {
                try driver._modify(owned, .write, lent: POSIX.Kernel.Descriptor.invalid)
            }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.invalidDescriptor) { try driver._modify(lent, .write) }
            #expect(throws: POSIX.Kernel.Event.Driver.Error.invalidDescriptor) { try driver._deregister(lent) }
            try driver._modify(owned, .write)
            try driver._modify(lent, .write, lent: POSIX.Kernel.Descriptor.invalid)
            driver._close()
        }

        @Test
        func `an ended registration is removed once, with the interest it had last`() throws {
            var removed: [POSIX.Kernel.Event.Interest] = []
            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, interest in removed.append(interest) },
                arm: { _, _, _ in },
                poll: { _, _ in 0 },
                close: {}
            )
            let owned = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .edge)
            let lent = try driver._attach(POSIX.Kernel.Descriptor.invalid, .read)
            try driver._modify(owned, [.read, .write])
            try driver._modify(lent, .write, lent: POSIX.Kernel.Descriptor.invalid)
            for _ in 0..<2 {
                try driver._deregister(owned)
                try driver._detach(lent, POSIX.Kernel.Descriptor.invalid)
            }
            #expect(removed == [[.read, .write], .write])
            driver._close()
        }

        @Test
        func `events of ended registrations are left out and the others keep their order`() throws {
            var reports: [POSIX.Kernel.Event] = []
            let driver = Self.refusing([]) { output in
                for (index, event) in reports.enumerated() { output[index] = event }
                return reports.count
            }
            let ids = try (0..<4).map { _ in try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .edge) }
            try driver._deregister(ids[0])
            try driver._deregister(ids[2])
            reports = ids.map { POSIX.Kernel.Event(id: $0, interest: .read) }

            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 6)
            let count = try driver._poll(nil, &buffer)
            #expect(count == 2)
            #expect(buffer.prefix(count).map(\.id) == [ids[1], ids[3]])
            driver._close()
        }

        @Test
        func `a hangup of the reader ends an armed interest in hangup`() throws {
            var arms: [POSIX.Kernel.Event.Interest] = []
            var report = POSIX.Kernel.Event.empty
            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, interest in arms.append(interest) },
                poll: { _, output in
                    output[0] = report
                    return 1
                },
                close: {}
            )
            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, [.read, .write], .oneShot)
            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 1)

            try driver._arm(id, [.read, .readable, .hangup, .write])
            arms = []
            report = POSIX.Kernel.Event(id: id, interest: .read, flags: .hangup(.read))
            _ = try driver._poll(nil, &buffer)
            #expect(arms == [.write])

            try driver._arm(id, [.read, .hangup])
            arms = []
            report = POSIX.Kernel.Event(id: id, interest: .read)
            _ = try driver._poll(nil, &buffer)
            #expect(arms == [[.hangup, .write]])
            driver._close()
        }

        @Test
        func `an event is reported although its descriptor cannot be armed again`() throws {
            var refuses = false
            let id = POSIX.Kernel.Event.ID(_unchecked: 1)
            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, _ throws(POSIX.Kernel.Event.Driver.Error) in if refuses { throw .platform(.EPERM) } },
                poll: { _, output in
                    output[0] = POSIX.Kernel.Event(id: id, interest: .read)
                    return 1
                },
                close: {}
            )
            #expect(try driver._register(POSIX.Kernel.Descriptor.invalid, [.read, .write], .oneShot) == id)
            try driver._arm(id, [.read, .write])
            refuses = true
            var buffer = [POSIX.Kernel.Event](repeating: .empty, count: 1)
            #expect(try driver._poll(nil, &buffer) == 1)
            #expect(buffer == [POSIX.Kernel.Event(id: id, interest: .read)])
            driver._close()
        }

        @Test
        func `a source hands arming and closing to its driver`() throws {
            var calls: [Swift.String] = []
            let source = POSIX.Kernel.Event.Source(
                driver: POSIX.Kernel.Event.Driver(
                    add: { _, _, _, _ in calls.append("add") },
                    modify: { _, _, _, _, _ in },
                    remove: { _, _, _ in },
                    arm: { _, _, _ in calls.append("arm") },
                    poll: { _, _ in 0 },
                    close: { calls.append("close") }
                ),
                wakeup: POSIX.Kernel.Wakeup.Channel(signal: {})
            )
            let id = try source.register(descriptor: POSIX.Kernel.Descriptor.invalid, interest: .read)
            try source.arm(id: id, interest: .read)
            source.close()
            #expect(calls == ["add", "arm", "close"])
        }

        @Test
        func `an event says every interest and option by name`() {
            let event = POSIX.Kernel.Event(
                id: .init(_unchecked: 7),
                interest: [.read, .write, .priority, .timer, .readable, .hangup],
                flags: [.error, .hangup, .hangup(.read), .hangup(.write)]
            )
            #expect(event.interest.description == "read|write|priority|timer|readable|hangup")
            #expect(event.flags.description == "error|hangup|readHangup|writeHangup")
            #expect(
                event.description == "Event(id: 7, interest: read|write|priority|timer|readable|hangup, flags: error|hangup|readHangup|writeHangup)"
            )
            #expect(POSIX.Kernel.Event.empty.description == "Event(id: 0, interest: none)")
            #expect(POSIX.Kernel.Event.Options([]).description == "none")
        }

        @Test
        func `closing ends every timer and closes once, also when a timer cannot be removed`() throws {
            var removed = 0
            var closed = 0
            let driver = POSIX.Kernel.Event.Driver(
                add: { _, _, _, _ in },
                modify: { _, _, _, _, _ in },
                remove: { _, _, _ in },
                arm: { _, _, _ in },
                poll: { _, _ in 0 },
                close: { closed += 1 },
                timer: POSIX.Kernel.Event.Driver.Timer(
                    add: { _ in },
                    arm: { _, _ in },
                    disarm: { _ in },
                    remove: { _ throws(POSIX.Kernel.Event.Driver.Error) in
                        removed += 1
                        throw .platform(.EBADF)
                    }
                )
            )
            let first = try driver._timer()
            _ = try driver._timer()
            let id = try driver._register(POSIX.Kernel.Descriptor.invalid, .read, .edge)
            driver._close()
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) { try driver._modify(id, .read) }
            #expect(removed == 2)
            #expect(closed == 1)
            #expect(throws: POSIX.Kernel.Event.Driver.Error.notRegistered) { try driver._schedule(first, nil) }
        }
    }

#endif
