#if os(Linux)

    import Kernel_Test_Support
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Kernel
    @testable import Kernel_File

    @Suite struct `Kernel.File.Rename Tests` {

        @Test(.hang)
        func `a rename that contradicts itself keeps the error number`() {
            let error = #expect(throws: ISO.`9945`.Kernel.File.Rename.Error.self) {
                try unsafe Kernel.File.Rename.renameat2(
                    oldDirFD: -1,
                    oldPath: "/",
                    newDirFD: -1,
                    newPath: "/",
                    flags: [.noreplace, .exchange]
                )
            }
            #expect(error?.code == .EINVAL)
        }
    }

#endif
