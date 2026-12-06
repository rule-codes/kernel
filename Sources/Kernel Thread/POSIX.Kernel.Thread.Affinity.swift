extension POSIX.Kernel.Thread {

    public struct Affinity: Sendable, Equatable {

        public let kind: Kind

        public init(kind: Kind) {
            self.kind = kind
        }
    }
}

extension POSIX.Kernel.Thread.Affinity {

    public static let any = Self(kind: .any)

    public static func cores(_ cores: some Swift.Sequence<Int>) -> Self {
        Self(kind: .cores(Set(cores)))
    }

    /// The processors of one NUMA node.
    public static func node(_ id: CPU.NUMA.Node.ID) -> Self {
        Self(kind: .numaNode(Int(bitPattern: id.underlying)))
    }

    @available(*, deprecated, message: "rewrite: node(CPU.NUMA.Node.ID(Ordinal(UInt(bitPattern: $0))))")
    @_disfavoredOverload
    public static func numaNode(_ id: Int) -> Self {
        Self(kind: .numaNode(id))
    }
}

#if os(Linux)
    internal import Linux_Kernel
#elseif os(Windows)
    internal import Windows_32_Kernel_System
    internal import Windows_32_Kernel_Thread
#endif

extension POSIX.Kernel.Thread.Affinity {

    public static var support: Support {
        #if os(Linux)
            .enforced
        #elseif os(Windows)
            .enforced
        #else
            .none
        #endif
    }

    public static func apply(
        _ affinity: POSIX.Kernel.Thread.Affinity
    ) throws(POSIX.Kernel.Thread.Affinity.Error) {
        switch affinity.kind {
        case .any:
            return

        case .cores(let cores):
            try pin(to: cores)

        case .numaNode(let node):
            try pin(to: cpus(of: node))
        }
    }
}

extension POSIX.Kernel.Thread.Affinity {

    private static func pin(
        to cores: Set<Int>
    ) throws(POSIX.Kernel.Thread.Affinity.Error) {
        #if os(Linux)
            do throws(Linux.Kernel.Thread.Affinity.Error) {
                try Linux.Kernel.Thread.Affinity.setMask(cores: cores)
            } catch {
                switch error {
                case .platform(let code):
                    throw .platform(code)
                }
            }

        #elseif os(Windows)
            do throws(Microsoft.Windows.`32`.Kernel.Thread.Affinity.Error) {
                try Microsoft.Windows.`32`.Kernel.Thread.Affinity.setMask(cores: cores)
            } catch {
                switch error {
                case .unsupported:
                    throw .unsupported

                case .invalidNode(let node):
                    throw .invalidNode(node)

                case .tooManyCPUs:
                    throw .tooManyCPUs

                case .platform(let code):
                    throw .platform(code)
                }
            }

        #else
            throw .unsupported
        #endif
    }

    private static func cpus(
        of node: Int
    ) throws(POSIX.Kernel.Thread.Affinity.Error) -> Set<Int> {
        #if os(Linux) || os(Windows)
            guard case .nonUniform(let nodes) = CPU.NUMA.state,
                let match = nodes.first(where: { Int(bitPattern: $0.id.underlying) == node })
            else {
                throw .invalidNode(node)
            }
            return Set(match.processors.map(Int.init))

        #else
            throw .unsupported
        #endif
    }
}
