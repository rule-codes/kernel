#if os(Windows)
    public import Path

    extension Windows.Kernel.File.Clone {

        // UNFROZEN: a list of clone kinds that gains cases as platforms add them.
        public enum Capability: Sendable, Equatable {

            case reflink

            case none
        }
    }

    extension Windows.Kernel.File.Clone.Capability {

        public static func probe(at path: borrowing Path) -> Windows.Kernel.File.Clone.Capability {
            _ = path
            return .none
        }
    }
#endif
