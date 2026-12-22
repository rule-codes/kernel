import Kernel_File
import Kernel_Test_Support
import Path
import Testing

@Suite struct `Swift.String Tests` {
    @Test func `the string holds the text the path was made from`() throws {
        let text = Kernel.Temporary.path(prefix: "string-of-path")
        let path = try Path(validating: text)
        #expect(Swift.String(path) == text)
    }
}
