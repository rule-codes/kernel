#if os(Windows)
    public import Path

    extension Windows.Kernel.File.Clone {

        @frozen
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
