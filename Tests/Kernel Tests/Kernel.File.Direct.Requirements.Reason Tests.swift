#if !os(Windows)

    import Kernel
    import Kernel_File
    import Tagged
    import Testing

    enum `Kernel.File.Direct.Requirements.Reason Tests` {}

    extension `Kernel.File.Direct.Requirements.Reason Tests` {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension `Kernel.File.Direct.Requirements.Reason Tests`.Test {
        @Suite struct `Edge Case` {}
    }

    extension `Kernel.File.Direct.Requirements.Reason Tests`.Test.Unit {
        @Test
        func `platformUnsupported case exists`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.platformUnsupported
            if case .platformUnsupported = reason {
            } else {
                Issue.record("Expected .platformUnsupported case")
            }
        }

        @Test
        func `sectorSizeUndetermined case exists`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.sectorSizeUndetermined
            if case .sectorSizeUndetermined = reason {
            } else {
                Issue.record("Expected .sectorSizeUndetermined case")
            }
        }

        @Test
        func `filesystemUnsupported case exists`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.filesystemUnsupported
            if case .filesystemUnsupported = reason {
            } else {
                Issue.record("Expected .filesystemUnsupported case")
            }
        }

        @Test
        func `invalidHandle case exists`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.invalidHandle
            if case .invalidHandle = reason {
            } else {
                Issue.record("Expected .invalidHandle case")
            }
        }
    }

    extension `Kernel.File.Direct.Requirements.Reason Tests`.Test.Unit {
        @Test
        func `platformUnsupported description`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.platformUnsupported
            #expect(reason.description == "Platform does not support strict Direct I/O")
        }

        @Test
        func `sectorSizeUndetermined description`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.sectorSizeUndetermined
            #expect(reason.description == "Could not determine sector size")
        }

        @Test
        func `filesystemUnsupported description`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.filesystemUnsupported
            #expect(reason.description == "Filesystem does not support Direct I/O")
        }

        @Test
        func `invalidHandle description`() {
            let reason = POSIX.Kernel.File.Direct.Requirements.Reason.invalidHandle
            #expect(reason.description == "Invalid file handle")
        }
    }

    extension `Kernel.File.Direct.Requirements.Reason Tests`.Test.Unit {
        @Test
        func `Reason is Sendable`() {
            let reason: any Sendable = POSIX.Kernel.File.Direct.Requirements.Reason.platformUnsupported
            #expect(reason is POSIX.Kernel.File.Direct.Requirements.Reason)
        }

        @Test
        func `Reason is Equatable`() {
            let a = POSIX.Kernel.File.Direct.Requirements.Reason.platformUnsupported
            let b = POSIX.Kernel.File.Direct.Requirements.Reason.platformUnsupported
            let c = POSIX.Kernel.File.Direct.Requirements.Reason.sectorSizeUndetermined
            #expect(a == b)
            #expect(a != c)
        }

        @Test
        func `Reason is CustomStringConvertible`() {
            let reason: any CustomStringConvertible = POSIX.Kernel.File.Direct.Requirements.Reason
                .platformUnsupported
            #expect(!reason.description.isEmpty)
        }
    }

    extension `Kernel.File.Direct.Requirements.Reason Tests`.Test.`Edge Case` {
        @Test
        func `all reasons are distinct`() {
            let reasons: [POSIX.Kernel.File.Direct.Requirements.Reason] = [
                .platformUnsupported,
                .sectorSizeUndetermined,
                .filesystemUnsupported,
                .invalidHandle,
            ]

            for i in (0..<reasons.count) {
                for j in ((i + 1)..<reasons.count) {
                    #expect(reasons[i] != reasons[j])
                }
            }
        }

        @Test
        func `all descriptions are distinct`() {
            let descriptions = [
                POSIX.Kernel.File.Direct.Requirements.Reason.platformUnsupported.description,
                POSIX.Kernel.File.Direct.Requirements.Reason.sectorSizeUndetermined.description,
                POSIX.Kernel.File.Direct.Requirements.Reason.filesystemUnsupported.description,
                POSIX.Kernel.File.Direct.Requirements.Reason.invalidHandle.description,
            ]

            let uniqueDescriptions = Set(descriptions)
            #expect(uniqueDescriptions.count == descriptions.count)
        }

        @Test
        func `all descriptions are non-empty`() {
            let reasons: [POSIX.Kernel.File.Direct.Requirements.Reason] = [
                .platformUnsupported,
                .sectorSizeUndetermined,
                .filesystemUnsupported,
                .invalidHandle,
            ]

            for reason in reasons {
                #expect(!reason.description.isEmpty)
            }
        }
    }

#endif
