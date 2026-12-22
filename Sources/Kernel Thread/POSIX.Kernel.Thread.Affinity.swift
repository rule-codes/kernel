#if !os(Windows)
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

        public static func node(_ id: CPU.NUMA.Node.ID) -> Self {
            Self(kind: .numaNode(Int(bitPattern: id.underlying)))
        }
    }

    #if os(Linux)
        internal import Linux_Kernel
    #endif

    extension POSIX.Kernel.Thread.Affinity {

        public static var support: Support {
            #if os(Linux)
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

            #else
                throw .unsupported
            #endif
        }

        package static func cpus(
            of node: Int,
            in nodes: [CPU.NUMA.Node]
        ) throws(POSIX.Kernel.Thread.Affinity.Error) -> Set<Int> {
            for candidate in nodes where Int(bitPattern: candidate.id.underlying) == node {
                var processors = Set<Int>()
                for processor in candidate.processors { processors.insert(Int(processor)) }
                return processors
            }
            throw .invalidNode(node)
        }

        private static func cpus(
            of node: Int
        ) throws(POSIX.Kernel.Thread.Affinity.Error) -> Set<Int> {
            #if os(Linux)
                guard case .nonUniform(let nodes) = CPU.NUMA.state else {
                    throw .invalidNode(node)
                }
                return try cpus(of: node, in: nodes)

            #else
                throw .unsupported
            #endif
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Thread.Affinity: Swift.Hashable {}
#endif
