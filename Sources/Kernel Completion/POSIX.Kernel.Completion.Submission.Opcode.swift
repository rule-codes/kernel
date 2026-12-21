#if !os(Windows)
    public import Memory

    public import Kernel_Event

    extension POSIX.Kernel.Completion.Submission {

        public enum Opcode: Sendable, Equatable, Hashable {

            case noOperation

            case read(
                address: Memory.Address,
                length: Memory.Address.Count,
                offset: POSIX.Kernel.File.Offset?
            )

            case write(
                address: Memory.Address,
                length: Memory.Address.Count,
                offset: POSIX.Kernel.File.Offset?
            )

            case registered(POSIX.Kernel.Completion.Buffer.Registered.Operation)

            case close

            // SOURCE: Linux io_uring, io_uring_enter(2), IORING_OP_ACCEPT
            case accept

            case connect(
                address: Memory.Address,
                length: Memory.Address.Count
            )

            case send(
                address: Memory.Address,
                length: Memory.Address.Count
            )

            case receive(
                address: Memory.Address,
                length: Memory.Address.Count
            )

            case cancel(target: POSIX.Kernel.Completion.Token)

            case synchronize

            case readiness(events: POSIX.Kernel.Event.Interest)
        }
    }
#endif
