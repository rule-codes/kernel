#if os(macOS) || os(Linux)
    import Kernel
    import Kernel_Thread
    import Testing

    enum `Kernel.Thread.Handle.Identity Tests` {}

    extension `Kernel.Thread.Handle.Identity Tests` {
        @Test
        static func `a spawned thread's name is read by its identity`() throws {
            let options = Kernel.Thread.Spawn.Options(name: "identity-name")
            let handle = try Kernel.Thread.spawn(options) {
                #expect(Kernel.Thread.Handle.Identity.current.name == "identity-name")
            }
            let identity = handle.relinquish()
            try unsafe identity.join()
        }
    }
#endif
