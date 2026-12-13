#if !os(Windows)

    import Kernel_Event
    import Tagged
    import Testing

    @testable import Kernel_Completion

    enum `Kernel.Completion.Submission.Opcode Tests` {}

    extension `Kernel.Completion.Submission.Opcode Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Completion.Submission.Opcode Tests`.Test {
        @Suite struct `Exhaustiveness` {}
    }

    extension `Kernel.Completion.Submission.Opcode Tests`.Test.Unit {
        @Test
        func `same cancel targets compare equal`() {
            let a: POSIX.Kernel.Completion.Submission.Opcode = .cancel(target: 42)
            let b: POSIX.Kernel.Completion.Submission.Opcode = .cancel(target: 42)
            #expect(a == b)
        }

        @Test
        func `different cancel targets compare unequal`() {
            let a: POSIX.Kernel.Completion.Submission.Opcode = .cancel(target: 1)
            let b: POSIX.Kernel.Completion.Submission.Opcode = .cancel(target: 2)
            #expect(a != b)
        }

        @Test
        func `different opcode variants compare unequal`() {
            let a: POSIX.Kernel.Completion.Submission.Opcode = .noOperation
            let b: POSIX.Kernel.Completion.Submission.Opcode = .close
            #expect(a != b)
        }

        @Test
        func `read opcodes with matching fields compare equal`() {
            let address: Memory.Address = 0x1000
            let length: Memory.Address.Count = 256
            let a: POSIX.Kernel.Completion.Submission.Opcode = .read(
                address: address,
                length: length,
                offset: 64
            )
            let b: POSIX.Kernel.Completion.Submission.Opcode = .read(
                address: address,
                length: length,
                offset: 64
            )
            #expect(a == b)
        }

        @Test
        func `read opcode with nil offset differs from read with zero offset`() {
            let address: Memory.Address = 0x1000
            let length: Memory.Address.Count = 256
            let streamMode: POSIX.Kernel.Completion.Submission.Opcode = .read(
                address: address,
                length: length,
                offset: nil
            )
            let positional: POSIX.Kernel.Completion.Submission.Opcode = .read(
                address: address,
                length: length,
                offset: 0
            )
            #expect(streamMode != positional)
        }
    }

    extension `Kernel.Completion.Submission.Opcode Tests`.Test.Exhaustiveness {

        #if !os(Windows)
            @Test
            func `switch covers every variant`() {
                let address: Memory.Address = 0x10
                let length: Memory.Address.Count = 1
                let variants: [POSIX.Kernel.Completion.Submission.Opcode] = [
                    .noOperation,
                    .read(address: address, length: length, offset: nil),
                    .write(address: address, length: length, offset: nil),
                    .registered(.read(slot: .zero, length: length, offset: nil)),
                    .registered(.write(slot: .zero, length: length, offset: nil)),
                    .close,
                    .accept,
                    .connect(address: address, length: length),
                    .send(address: address, length: length),
                    .receive(address: address, length: length),
                    .cancel(target: 1),
                    .synchronize,
                    .readiness(events: [.read]),
                ]
                var seen = 0
                for opcode in variants {
                    switch opcode {
                    case .noOperation, .close, .accept, .synchronize:
                        seen += 1

                    case .read, .write, .registered, .connect, .send, .receive:
                        seen += 1

                    case .cancel, .readiness:
                        seen += 1
                    }
                }
                #expect(seen == variants.count)
            }
        #endif
    }

#endif
