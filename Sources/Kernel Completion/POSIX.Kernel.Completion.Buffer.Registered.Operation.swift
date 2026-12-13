#if !os(Windows)
    public import Memory

    extension POSIX.Kernel.Completion.Buffer.Registered {

        public enum Operation: Sendable, Equatable, Hashable {

            case read(
                slot: Slot,
                length: Memory.Address.Count,
                offset: POSIX.Kernel.File.Offset?
            )

            case write(
                slot: Slot,
                length: Memory.Address.Count,
                offset: POSIX.Kernel.File.Offset?
            )
        }
    }

    extension POSIX.Kernel.Completion.Buffer.Registered.Operation {

        public var slot: POSIX.Kernel.Completion.Buffer.Registered.Slot {
            switch self {
            case .read(let slot, _, _): slot
            case .write(let slot, _, _): slot
            }
        }
    }
#endif
