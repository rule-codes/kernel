import Kernel
import Kernel_Thread
import Testing

@Suite struct `Kernel.Thread.run Tests` {
    @Test
    func `the value a body makes from what it borrows comes back once its thread has ended`() throws {
        var calls: [Int] = []
        let sum = try Kernel.Thread.run(.init(name: "sum")) {
            calls.append(1)
            return [1, 2, 3].reduce(0, +)
        }
        #expect(sum == 6)
        #expect(calls == [1])
    }

    @Test
    func `the body runs on a thread of its own, with the stack asked for`() throws {
        func depth(_ left: Int) -> Int {
            withUnsafeTemporaryAllocation(byteCount: 1024, alignment: 1) { room in
                unsafe room.initializeMemory(as: UInt8.self, repeating: 1)
                return left == 0 ? 0 : depth(left - 1) + Int(unsafe room[0])
            }
        }
        #expect(try Kernel.Thread.run(.init(stack: .init(size: 67_108_864))) { depth(20_000) } == 20_000)
    }

    #if !os(Windows)
        @Test
        func `a thread that cannot be made runs nothing`() {
            var ran = false
            #expect(throws: Kernel.Thread.Error.self) { try Kernel.Thread.run(.init(stack: .init(size: 1))) { ran = true } }
            #expect(!ran)
        }
    #endif
}
