import CPU
import Kernel_Thread
import Ordinal
import Synchronization
import Testing

#if os(Linux)
    import Linux_Kernel
#endif

#if !os(Windows)
    @Suite struct `POSIX.Kernel.Thread.Affinity Tests` {
        private static let nodes = [
            CPU.NUMA.Node(id: .init(Ordinal(UInt(0))), processors: [.init(_unchecked: Ordinal(UInt(0)))]),
            CPU.NUMA.Node(
                id: .init(Ordinal(UInt(1))),
                processors: [.init(_unchecked: Ordinal(UInt(2))), .init(_unchecked: Ordinal(UInt(3)))]
            ),
        ]

        @Test func `a node gives its own processors`() throws {
            #expect(try POSIX.Kernel.Thread.Affinity.cpus(of: 1, in: Self.nodes) == [2, 3])
        }

        @Test func `a node that is not listed is refused`() {
            #expect(throws: POSIX.Kernel.Thread.Affinity.Error.invalidNode(7)) {
                _ = try POSIX.Kernel.Thread.Affinity.cpus(of: 7, in: Self.nodes)
            }
        }

        @Test func `only a machine with several nodes has nodes`() {
            #expect(POSIX.Kernel.Thread.Affinity.nodes(of: .nonUniform(nodes: Self.nodes)) == Self.nodes)
            #expect(POSIX.Kernel.Thread.Affinity.nodes(of: .uniform).isEmpty)
            #expect(POSIX.Kernel.Thread.Affinity.nodes(of: .unavailable).isEmpty)
        }

        #if os(Linux)
            @Test func `a thread on a node runs on that node's processors`() throws {
                let processor = try #require(try Linux.Kernel.Thread.Affinity.cores().max())
                let seen = Atomic<Int>(-1)
                let handle = try POSIX.Kernel.Thread.spawn {
                    let node = CPU.NUMA.Node(
                        id: .init(Ordinal(UInt(5))),
                        processors: [.init(_unchecked: Ordinal(UInt(bitPattern: processor)))]
                    )
                    do {
                        try POSIX.Kernel.Thread.Affinity.apply(.node(node.id), among: [node])
                        let cores = try Linux.Kernel.Thread.Affinity.cores()
                        seen.store(cores.count == 1 ? cores.min() ?? -2 : -3, ordering: .releasing)
                    } catch {}
                }
                try handle.join()
                #expect(seen.load(ordering: .acquiring) == processor)
            }
        #endif
    }
#endif
