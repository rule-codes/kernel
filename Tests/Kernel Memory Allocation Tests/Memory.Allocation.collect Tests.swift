import Kernel_Memory_Allocation
import Testing

@Suite struct `Memory.Allocation.collect Tests` {

    @Test
    func `a collect leaves the memory in use as it was`() {
        let held = Array(repeating: 7, count: 100_000)

        Memory.Allocation.collect()

        #expect(held.allSatisfy { $0 == 7 })
    }
}
