import Kernel
import Standard_Library_Extensions
import Testing

enum `Random Tests` {}

extension `Random Tests` {
    @Suite
    struct Test {
    }
}

extension `Random Tests`.Test {
    @Suite struct Fill {}
}

extension `Random Tests`.Test.Fill {
    @Test
    func `fill(_:) on a 32-byte buffer produces non-zero bytes on every platform`() throws(Random
        .Error)
    {
        var buffer = [UInt8](repeating: 0, count: 32)
        var span = buffer.mutableSpan
        var bytes = span.mutableBytes
        try Random.fill(&bytes)
        #expect(buffer.contains { $0 != 0 })
    }

    @Test
    func `fill(_:) on an empty buffer is a no-op`() throws(Random.Error) {
        var buffer = [UInt8]()
        var span = buffer.mutableSpan
        var bytes = span.mutableBytes
        try Random.fill(&bytes)
        #expect(buffer.isEmpty)
    }

    @Test
    func `successive fill(_:) calls produce different bytes`() throws(Random.Error) {
        var first = [UInt8](repeating: 0, count: 32)
        var second = [UInt8](repeating: 0, count: 32)
        var firstSpan = first.mutableSpan
        var firstBytes = firstSpan.mutableBytes
        try Random.fill(&firstBytes)
        var secondSpan = second.mutableSpan
        var secondBytes = secondSpan.mutableBytes
        try Random.fill(&secondBytes)
        #expect(first != second)
    }
}

extension `Random Tests`.Test {
    @Suite struct System {}
}

extension `Random Tests`.Test.System {
    @Test
    func `draws non-zero bytes from the platform generator`() throws(Random.Error) {
        var generator = Random.System()
        var buffer = [UInt8](repeating: 0, count: 32)
        var span = buffer.mutableSpan
        var bytes = span.mutableBytes
        try generator.fill(&bytes)
        #expect(buffer.contains { $0 != 0 })
    }
}
