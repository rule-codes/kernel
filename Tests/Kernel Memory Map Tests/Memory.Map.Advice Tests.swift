import Kernel
import Kernel_Test_Support
import Standard_Library_Extensions_Test_Support
import Testing

@testable import Kernel_Memory_Map

#if os(Linux)
    import Foundation
#endif

extension Memory.Map.Advice {
    enum Test {
        @Suite struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

#if os(macOS) || os(Linux)
    extension Memory.Map.Advice.Test.Unit {
        @Test
        func `sequential advice on mapping`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])
            Memory.Map.Advice.sequential(map)
            map.unmap()
        }

        @Test
        func `random advice on mapping`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])
            Memory.Map.Advice.random(map)
            map.unmap()
        }

        @Test
        func `prefetch advice on mapping`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])
            Memory.Map.Advice.prefetch(map)
            map.unmap()
        }

        @Test
        func `forget advice on mapping`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])
            Memory.Map.Advice.forget(map)
            map.unmap()
        }

        @Test
        func `normal advice on mapping`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])
            Memory.Map.Advice.normal(map)
            map.unmap()
        }

        @Test
        func `advise method on map`() throws {
            let map = try Memory.Map(anonymousLength: 4096, access: [.read, .write])
            map.advise(.sequential)
            map.advise(.random)
            map.advise(.normal)
            map.unmap()
        }
    }
#endif

#if os(Linux)
    extension Memory.Map.Advice.Test.Unit {

        static func flags(of map: borrowing Memory.Map) throws -> [Substring] {
            let base = try #require(map.region?.base)
            let start = Swift.String(base.bitPattern, radix: 16) + "-"
            let text = try String(contentsOfFile: "/proc/self/smaps", encoding: .utf8)
            let lines = text.split(separator: "\n").drop { !$0.hasPrefix(start) }
            return try #require(lines.first { $0.hasPrefix("VmFlags:") }).split(separator: " ")
        }

        @Test(.hang)
        func `the kernel keeps the advice that is given last`() throws {
            let file = try Kernel.File.Test.temporary(content: "advice")
            let map = try Memory.Map(fileDescriptor: file.descriptor, range: .whole, safety: .unchecked)
            Memory.Map.Advice.sequential(map)
            let sequential = try Self.flags(of: map)
            Memory.Map.Advice.random(map)
            let random = try Self.flags(of: map)
            Memory.Map.Advice.normal(map)
            let normal = try Self.flags(of: map)
            map.unmap()
            Kernel.File.Test.delete(file)
            #expect(sequential.contains("sr") && !sequential.contains("rr"))
            #expect(random.contains("rr") && !random.contains("sr"))
            #expect(!normal.contains("sr") && !normal.contains("rr"))
        }
    }
#endif

#if os(Windows)
    extension Memory.Map.Advice.Test.Unit {
        @Test
        func `advice is no-op on Windows`() throws {
            let map = try Memory.Map.anonymous(length: 4096, access: [.read, .write])
            map.advise(.sequential)
            map.unmap()
        }
    }
#endif

extension Memory.Map.Advice.Test.`Edge Case` {

}

extension Memory.Map.Advice.Test.Performance {

}
