#if !os(Windows)
    extension POSIX.Kernel.Thread.Affinity {

        public enum Kind: Sendable, Equatable {

            case any

            case cores(Set<Int>)

            case numaNode(Int)
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Thread.Affinity.Kind: Swift.Hashable {}
#endif
