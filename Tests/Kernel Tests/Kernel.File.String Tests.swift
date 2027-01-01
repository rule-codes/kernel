import Kernel_File
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `Kernel.File.String Tests` {
    @Test
    func `String in a file that imports Kernel File is Swift.String`() {
        func accept(_ s: String) -> Swift.String { s }
        #expect(accept("kernel") == "kernel")
    }
}
