#if os(Linux)

    import Error
    import Kernel_Event
    import Kernel_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Kernel

    @Suite struct `POSIX.Kernel.Event.Source Tests` {
        @Test(.hang) func `a changed interest is the one that is reported`() throws {
            let pipe = try Kernel.Event.Test.pipe()
            let source = try Kernel.Event.Source.platform()
            let writer = try Kernel.Descriptor.Duplicate.duplicate(pipe.write)

            let id = try source.register(descriptor: writer, interest: .read)
            try source.modify(id: id, interest: .write)

            let deadline = Clock.Continuous.Deadline.after(.seconds(5), from: Clock.Continuous.now)
            var events = [Kernel.Event](repeating: .empty, count: 1)
            let count = try Kernel.Event.Test.poll(source, until: deadline, into: &events)
            try #require(count == 1)
            #expect(events[0].id == id)
            let isWritable = events[0].interest.contains(.write)
            #expect(isWritable)

            source.close()
        }

        @Test(.hang) func `taking away with a descriptor that cannot be polled is reported`() throws {
            let source = try Kernel.Event.Source.platform()
            let path = Kernel.Temporary.path(prefix: "unpollable")
            defer { Kernel.Temporary.remove(path) }
            let file = try Path.scope(path) { path in
                try Kernel.File.Open.open(path: path, mode: .readWrite, permissions: .standard, options: [.create, .truncate])
            }

            let pipe = try Kernel.Event.Test.pipe()
            let id = try source.register(lent: pipe.read, interest: .read)
            #expect(throws: POSIX.Kernel.Event.Driver.Error.platform(.EPERM)) {
                try source.deregister(id: id, lent: file)
            }

            source.close()
        }
    }

#endif
