import Kernel_Completion
import Kernel_Test_Support
import Testing

@testable import Kernel

#if os(Linux)

    extension POSIX.Kernel.Completion.Submission.Options {
        @Suite struct Test {
            @Suite struct Unit {}
        }
    }

    extension POSIX.Kernel.Completion.Submission.Options.Test.Unit {
        @Test func `bufferSelect is nonzero`() {
            let flags = POSIX.Kernel.Completion.Submission.Options.bufferSelect
            #expect(flags.rawValue != 0)
        }

        @Test func `linked is nonzero`() {
            let flags = POSIX.Kernel.Completion.Submission.Options.linked
            #expect(flags.rawValue != 0)
        }

        @Test func `drain is nonzero`() {
            let flags = POSIX.Kernel.Completion.Submission.Options.drain
            #expect(flags.rawValue != 0)
        }

        @Test func `fixedFile is nonzero`() {
            let flags = POSIX.Kernel.Completion.Submission.Options.fixedFile
            #expect(flags.rawValue != 0)
        }

        @Test func `flag constants are distinct`() {
            let values: [UInt32] = [
                POSIX.Kernel.Completion.Submission.Options.bufferSelect.rawValue,
                POSIX.Kernel.Completion.Submission.Options.linked.rawValue,
                POSIX.Kernel.Completion.Submission.Options.drain.rawValue,
                POSIX.Kernel.Completion.Submission.Options.fixedFile.rawValue,
            ]

            let unique = Set(values)
            #expect(unique.count == values.count)
        }

        @Test func `each flag is a power of two`() {
            let flags: [POSIX.Kernel.Completion.Submission.Options] = [
                .bufferSelect,
                .linked,
                .drain,
                .fixedFile,
            ]

            for flag in flags {
                let raw = flag.rawValue
                #expect(raw.nonzeroBitCount == 1)
            }
        }
    }

#endif
