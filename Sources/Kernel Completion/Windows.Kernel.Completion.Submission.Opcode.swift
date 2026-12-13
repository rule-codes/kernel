#if os(Windows)
    public import Memory
    public import Microsoft_Windows_32_Kernel_Socket
    public import Windows_Kernel_File
    public import Windows_Kernel_Socket

    extension Windows.Kernel.Completion.Submission {

        public enum Opcode: Sendable {

            case noOperation

            case read(
                address: Memory.Address,
                length: Memory.Address.Count,
                offset: Windows.Kernel.File.Offset
            )

            case write(
                address: Memory.Address,
                length: Memory.Address.Count,
                offset: Windows.Kernel.File.Offset
            )

            // swift-linter:disable:next fleet word
            // REASON: names the accept(2) system call and AcceptEx, which take a connection; it is no verdict.
            case accept(family: Windows.Kernel.Socket.Family)

            case connect(address: Windows.Kernel.Socket.Address.Storage)

            case send(
                address: Memory.Address,
                length: Memory.Address.Count
            )

            case receive(
                address: Memory.Address,
                length: Memory.Address.Count
            )

            case cancel(target: Windows.Kernel.Completion.Token)
        }
    }
#endif
