#if os(Linux) || os(Windows)
    import Kernel
    import Kernel_Thread
    import Kernel_Test_Support
    import Synchronization
    import Testing

    extension Kernel.Thread.Affinity {
        enum Test {
            @Suite struct Unit {}
        }
    }

    extension Kernel.Thread.Affinity.Test.Unit {

        @Test
        func `affinity is enforced`() {
            #expect(Kernel.Thread.Affinity.support == .enforced)
        }

        @Test
        func `any applies without change`() throws {
            try Kernel.Thread.Affinity.apply(.any)
        }

        @Test
        func `cores and node build their kinds`() {
            #expect(Kernel.Thread.Affinity.cores([0, 1]).kind == .cores([0, 1]))
            #expect(Kernel.Thread.Affinity.node(CPU.NUMA.Node.ID(Ordinal(UInt(3)))).kind == .numaNode(3))
        }

        @Test
        func `a node that does not exist is refused`() {
            #expect(throws: Kernel.Thread.Affinity.Error.invalidNode(4096)) {
                try Kernel.Thread.Affinity.apply(.node(CPU.NUMA.Node.ID(Ordinal(UInt(4096)))))
            }
        }

        #if os(Windows)
            @Test
            func `a spawned thread pins itself to the first processor`() throws {
                let failed = Atomic<Bool>(false)
                let handle = try Windows.Kernel.Thread.spawn {
                    do throws(Windows.Kernel.Thread.Affinity.Error) {
                        try Windows.Kernel.Thread.Affinity.apply(.cores([0]))
                    } catch {
                        failed.store(true, ordering: .releasing)
                    }
                }
                try handle.join()
                #expect(failed.load(ordering: .acquiring) == false)
            }

            @Test
            func `a processor beyond the mask is refused`() {
                #expect(throws: Windows.Kernel.Thread.Affinity.Error.tooManyCPUs) {
                    try Windows.Kernel.Thread.Affinity.apply(.cores([64]))
                }
            }
        #endif
    }
#endif
