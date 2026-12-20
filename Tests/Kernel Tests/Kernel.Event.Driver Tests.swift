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

#endif
