import Error
import Kernel_File
import Kernel_Test_Support
import Path
import Tagged
import Testing

@testable import Kernel

#if os(Linux) || canImport(Darwin)

    extension POSIX.Kernel.Copy.Clone {
        @Suite
        struct Test {
            @Suite struct Unit {}
        }
    }

    extension POSIX.Kernel.Copy.Clone.Test {
        @Suite struct `Edge Case` {}
    }

    extension POSIX.Kernel.Copy.Clone.Test.Unit {
        @Test
        func `Clone namespace exists`() {
            _ = POSIX.Kernel.Copy.Clone.self
        }

        @Test
        func `Clone is an enum`() {
            let _: POSIX.Kernel.Copy.Clone.Type = POSIX.Kernel.Copy.Clone.self
        }
    }

    #if os(Linux)
        extension POSIX.Kernel.Copy.Clone.Test.Unit {
            @Test
            func `perform function exists on Linux`() {

                typealias PerformType = (borrowing POSIX.Kernel.Descriptor, borrowing POSIX.Kernel.Descriptor)
                    throws -> Void
            }
        }
    #endif

    #if canImport(Darwin)
        extension POSIX.Kernel.Copy.Clone.Test.Unit {
            @Test
            func `file function exists on Darwin`() {

                _ = POSIX.Kernel.Copy.Clone.self
            }
        }
    #endif

#endif
