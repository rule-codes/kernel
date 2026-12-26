import Kernel_File
import Testing

@Suite(.timeLimit(.minutes(1)))
struct `Kernel.File.String Tests` {
    @Test
    func `String in a file that imports Kernel File is Swift.String`() {
        func accept(_ s: String) -> Swift.String { s }
        #expect(accept("kernel") == "kernel")
    }
}
