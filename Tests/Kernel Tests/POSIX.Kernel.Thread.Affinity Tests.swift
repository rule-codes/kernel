import CPU
import Kernel_Thread
import Ordinal
import Testing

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
    }
#endif
