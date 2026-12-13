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

            // swift-linter:disable:next fleet word
            // REASON: names the accept(2) system call and io_uring's IORING_OP_ACCEPT, which take a connection; it is no verdict.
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
