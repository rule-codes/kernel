#if os(Windows)
    public import CPU
    public import Microsoft_Windows_32_Kernel_System
    public import Microsoft_Windows_32_Kernel_Thread
    public import Windows_Kernel_Thread

    extension Windows.Kernel.Thread.Affinity {

        public static func node(_ id: CPU.NUMA.Node.ID) -> Self {
            Self(kind: .numaNode(Int(bitPattern: id.underlying)))
        }

        public static var support: Support { .enforced }

        public static func apply(
            _ affinity: Windows.Kernel.Thread.Affinity
        ) throws(Windows.Kernel.Thread.Affinity.Error) {
            switch affinity.kind {
            case .any:
                return

            case .cores(let cores):
                try setMask(cores: cores)

            case .numaNode(let node):
                try setMask(cores: processors(of: node))
            }
        }
    }

    extension Windows.Kernel.Thread.Affinity {

        private static func processors(
            of node: Int
        ) throws(Windows.Kernel.Thread.Affinity.Error) -> Set<Int> {
            guard case .nonUniform(let nodes) = CPU.NUMA.state,
                let match = nodes.first(where: { Int(bitPattern: $0.id.underlying) == node })
            else {
                throw .invalidNode(node)
            }
            return Set(match.processors.map(Int.init))
        }
    }
#endif
