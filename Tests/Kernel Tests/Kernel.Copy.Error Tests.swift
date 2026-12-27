#if !os(Windows)

    @_spi(Syscall) import Error
    import Kernel_Test_Support
    @_spi(Syscall) import Path
    import Tagged
    import Testing

    @testable import Kernel
    import Kernel_File

    enum `Kernel.Copy.Error Tests` {}

    extension `Kernel.Copy.Error Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.Copy.Error Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.Copy.Error Tests`.Test.Unit {
        @Test
        func `invalidDescriptor case exists`() {
            let error = POSIX.Kernel.Copy.Error.invalidDescriptor
            if case .invalidDescriptor = error {
            } else {
                Issue.record("Expected .invalidDescriptor case")
            }
        }

        @Test
        func `crossDevice case exists`() {
            let error = POSIX.Kernel.Copy.Error.crossDevice
            if case .crossDevice = error {
            } else {
                Issue.record("Expected .crossDevice case")
            }
        }

        @Test
        func `unsupported case exists`() {
            let error = POSIX.Kernel.Copy.Error.unsupported
            if case .unsupported = error {
            } else {
                Issue.record("Expected .unsupported case")
            }
        }

        @Test
        func `noSpace case exists`() {
            let error = POSIX.Kernel.Copy.Error.noSpace
            if case .noSpace = error {
            } else {
                Issue.record("Expected .noSpace case")
            }
        }

        @Test
        func `io case exists`() {
            let error = POSIX.Kernel.Copy.Error.io
            if case .io = error {
            } else {
                Issue.record("Expected .io case")
            }
        }

        @Test
        func `permissionDenied case exists`() {
            let error = POSIX.Kernel.Copy.Error.permissionDenied
            if case .permissionDenied = error {
            } else {
                Issue.record("Expected .permissionDenied case")
            }
        }
    }

    extension `Kernel.Copy.Error Tests`.Test.Unit {
        @Test
        func `invalidDescriptor description`() {
            #expect(POSIX.Kernel.Copy.Error.invalidDescriptor.description == "invalid file descriptor")
        }

        @Test
        func `crossDevice description`() {
            #expect(POSIX.Kernel.Copy.Error.crossDevice.description == "cross-device copy not supported")
        }

        @Test
        func `unsupported description`() {
            #expect(POSIX.Kernel.Copy.Error.unsupported.description == "operation not supported")
        }

        @Test
        func `noSpace description`() {
            #expect(POSIX.Kernel.Copy.Error.noSpace.description == "no space left on device")
        }

        @Test
        func `io description`() {
            #expect(POSIX.Kernel.Copy.Error.io.description == "I/O error")
        }

        @Test
        func `permissionDenied description`() {
            #expect(POSIX.Kernel.Copy.Error.permissionDenied.description == "permission denied")
        }

        @Test
        func `an existing destination, a missing source and a platform code name themselves`() {
            #expect(POSIX.Kernel.Copy.Error.exists.description == "destination already exists")
            #expect(POSIX.Kernel.Copy.Error.notFound.description == "source not found")
            #expect(POSIX.Kernel.Copy.Error.platform(code: .EINTR).description == "platform error \(Error::Error.Code.EINTR)")
        }
    }

    extension `Kernel.Copy.Error Tests`.Test.Unit {
        @Test
        func `Error conforms to Swift.Error`() {
            let error: any Swift.Error = POSIX.Kernel.Copy.Error.invalidDescriptor
            #expect(error is POSIX.Kernel.Copy.Error)
        }

        @Test
        func `Error is Sendable`() {
            let error: any Sendable = POSIX.Kernel.Copy.Error.invalidDescriptor
            #expect(error is POSIX.Kernel.Copy.Error)
        }

        @Test
        func `Error is Equatable`() {
            let a = POSIX.Kernel.Copy.Error.invalidDescriptor
            let b = POSIX.Kernel.Copy.Error.invalidDescriptor
            let c = POSIX.Kernel.Copy.Error.crossDevice
            #expect(a == b)
            #expect(a != c)
        }

        @Test
        func `Error is Hashable`() {
            var set = Set<POSIX.Kernel.Copy.Error>()
            set.insert(.invalidDescriptor)
            set.insert(.crossDevice)
            set.insert(.invalidDescriptor)
            #expect(set.count == 2)
        }
    }

    extension `Kernel.Copy.Error Tests`.Test.`Edge Case` {
        @Test
        func `all cases are distinct`() {
            let cases: [POSIX.Kernel.Copy.Error] = [
                .invalidDescriptor,
                .crossDevice,
                .unsupported,
                .noSpace,
                .io,
                .permissionDenied,
            ]

            for i in (0..<cases.count) {
                for j in ((i + 1)..<cases.count) {
                    #expect(cases[i] != cases[j])
                }
            }
        }
    }

    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)

        import ISO_9945_C_Library

        extension `Kernel.Copy.Error Tests`.Test.Unit {
            @Test
            func `EBADF maps to invalidDescriptor`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: EBADF)
                #expect(error == .invalidDescriptor)
            }

            @Test
            func `EXDEV maps to crossDevice`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: EXDEV)
                #expect(error == .crossDevice)
            }

            @Test
            func `EINVAL maps to unsupported`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: EINVAL)
                #expect(error == .unsupported)
            }

            @Test
            func `ENOTSUP maps to unsupported`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: ENOTSUP)
                #expect(error == .unsupported)
            }

            @Test
            func `EOPNOTSUPP maps to unsupported`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: EOPNOTSUPP)
                #expect(error == .unsupported)
            }

            @Test
            func `ENOSPC maps to noSpace`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: ENOSPC)
                #expect(error == .noSpace)
            }

            @Test
            func `EIO maps to io`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: EIO)
                #expect(error == .io)
            }

            @Test
            func `EACCES maps to permissionDenied`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: EACCES)
                #expect(error == .permissionDenied)
            }

            @Test
            func `EPERM maps to permissionDenied`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: EPERM)
                #expect(error == .permissionDenied)
            }

            @Test
            func `ENOENT and EEXIST name the side that is wrong`() {
                #expect(POSIX.Kernel.Copy.Error(posixErrno: ENOENT) == .notFound)
                #expect(POSIX.Kernel.Copy.Error(posixErrno: EEXIST) == .exists)
            }

            @Test
            func `unknown error is passed through as a platform error`() {
                let error = POSIX.Kernel.Copy.Error(posixErrno: 999)
                #expect(error == .platform(code: .posix(999)))
            }
        }

    #endif

    #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)

        extension `Kernel.Copy.Error Tests`.Test.`Edge Case` {
            @Test
            func `EINTR from copy_file_range(2) is passed through as a platform error, not unsupported`() {
                #expect(POSIX.Kernel.Copy.Error(posixErrno: EINTR) == .platform(code: .posix(EINTR)))
            }

            @Test
            func `EDQUOT, ELOOP and ENAMETOOLONG are passed through as platform errors per POSIX.1-2024 errno`() {
                for value in [EDQUOT, ELOOP, ENAMETOOLONG] {
                    #expect(POSIX.Kernel.Copy.Error(posixErrno: value) == .platform(code: .posix(value)))
                }
            }

            @Test
            func `EINVAL and ENOTSUP still mean the copy mechanism is unsupported`() {
                #expect(POSIX.Kernel.Copy.Error(posixErrno: EINVAL) == .unsupported)
                #expect(POSIX.Kernel.Copy.Error(posixErrno: ENOTSUP) == .unsupported)
            }
        }
    #endif

#endif
