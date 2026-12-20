#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Error.Syscall Tests` {}

    extension `Kernel.File.Direct.Error.Syscall Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Error.Syscall Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Error.Syscall Tests`.Test.Unit {
        @Test
        func `platform case exists`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.platform(code: .posix(1), operation: .open)
            if case .platform = syscall {

            } else {
                Issue.record("Expected .platform case")
            }
        }

        @Test
        func `invalidDescriptor case exists`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.invalidDescriptor(operation: .read)
            if case .invalidDescriptor = syscall {

            } else {
                Issue.record("Expected .invalidDescriptor case")
            }
        }

        @Test
        func `alignmentViolation case exists`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.alignmentViolation(operation: .write)
            if case .alignmentViolation = syscall {

            } else {
                Issue.record("Expected .alignmentViolation case")
            }
        }

        @Test
        func `notSupported case exists`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.notSupported(operation: .open)
            if case .notSupported = syscall {

            } else {
                Issue.record("Expected .notSupported case")
            }
        }
    }

    extension `Kernel.File.Direct.Error.Syscall Tests`.Test.Unit {
        @Test
        func `Syscall conforms to Swift.Error`() {
            let syscall: any Swift.Error = POSIX.Kernel.File.Direct.Error.Syscall.platform(
                code: .posix(1),
                operation: .open
            )
            #expect(syscall is POSIX.Kernel.File.Direct.Error.Syscall)
        }

        @Test
        func `Syscall is Sendable`() {
            let syscall: any Sendable = POSIX.Kernel.File.Direct.Error.Syscall.platform(
                code: .posix(1),
                operation: .open
            )
            #expect(syscall is POSIX.Kernel.File.Direct.Error.Syscall)
        }

        @Test
        func `Syscall is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Error.Syscall.notSupported(operation: .open)
            let b = POSIX.Kernel.File.Direct.Error.Syscall.notSupported(operation: .open)
            let c = POSIX.Kernel.File.Direct.Error.Syscall.notSupported(operation: .read)
            #expect(a == b)
            #expect(a != c)
        }
    }

    extension `Kernel.File.Direct.Error.Syscall Tests`.Test.Unit {
        @Test
        func `platform stores error code`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.platform(code: .posix(42), operation: .open)
            if case .platform(let code, _) = syscall {
                if case .posix(let errno) = code {
                    #expect(errno == 42)
                } else {
                    Issue.record("Expected .posix code")
                }
            } else {
                Issue.record("Expected .platform case")
            }
        }

        @Test
        func `platform stores operation`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.platform(code: .posix(1), operation: .write)
            if case .platform(_, let operation) = syscall {
                if case .write = operation {

                } else {
                    Issue.record("Expected .write operation")
                }
            } else {
                Issue.record("Expected .platform case")
            }
        }

        @Test
        func `invalidDescriptor stores operation`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.invalidDescriptor(operation: .read)
            if case .invalidDescriptor(let operation) = syscall {
                if case .read = operation {

                } else {
                    Issue.record("Expected .read operation")
                }
            } else {
                Issue.record("Expected .invalidDescriptor case")
            }
        }

        @Test
        func `alignmentViolation stores operation`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.alignmentViolation(operation: .write)
            if case .alignmentViolation(let operation) = syscall {
                if case .write = operation {

                } else {
                    Issue.record("Expected .write operation")
                }
            } else {
                Issue.record("Expected .alignmentViolation case")
            }
        }

        @Test
        func `notSupported stores operation`() {
            let syscall = POSIX.Kernel.File.Direct.Error.Syscall.notSupported(operation: .open)
            if case .notSupported(let operation) = syscall {
                if case .open = operation {

                } else {
                    Issue.record("Expected .open operation")
                }
            } else {
                Issue.record("Expected .notSupported case")
            }
        }
    }

    extension `Kernel.File.Direct.Error.Syscall Tests`.Test.`Edge Case` {
        @Test
        func `different cases with same operation are distinct`() {
            let invalidDesc = POSIX.Kernel.File.Direct.Error.Syscall.invalidDescriptor(operation: .read)
            let alignment = POSIX.Kernel.File.Direct.Error.Syscall.alignmentViolation(operation: .read)
            let notSupp = POSIX.Kernel.File.Direct.Error.Syscall.notSupported(operation: .read)
            #expect(invalidDesc != alignment)
            #expect(alignment != notSupp)
            #expect(invalidDesc != notSupp)
        }

        @Test
        func `platform errors with different codes are distinct`() {
            let error1 = POSIX.Kernel.File.Direct.Error.Syscall.platform(code: .posix(1), operation: .open)
            let error2 = POSIX.Kernel.File.Direct.Error.Syscall.platform(code: .posix(2), operation: .open)
            #expect(error1 != error2)
        }

        @Test
        func `platform errors with different operations are distinct`() {
            let error1 = POSIX.Kernel.File.Direct.Error.Syscall.platform(code: .posix(1), operation: .read)
            let error2 = POSIX.Kernel.File.Direct.Error.Syscall.platform(code: .posix(1), operation: .write)
            #expect(error1 != error2)
        }
    }

#endif
