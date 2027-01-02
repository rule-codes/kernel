import Cardinal
import Kernel_Memory_Allocation
import Standard_Library_Extensions_Test_Support
import Testing

@Suite
struct `Memory.Allocation.Count Tests` {
    @Test
    func `a count since an earlier one is what came between, in calls and in bytes`() {
        let earlier = Memory.Allocation.Count(calls: 2, bytes: 48)
        let later = Memory.Allocation.Count(calls: 5, bytes: 112)
        #expect(later.since(earlier) == Memory.Allocation.Count(calls: 3, bytes: 64))
        #expect(earlier.since(later) == Memory.Allocation.Count())
    }

    #if os(macOS) || os(Linux)
        @Test(.hang)
        func `a measured call counts what its own thread took`() async {
            await #expect(processExitsWith: .success) {
                let count = Memory.Allocation.Count.measure {
                    let taken = UnsafeMutableRawPointer.allocate(byteCount: 1 << 20, alignment: 16)
                    unsafe taken.deallocate()
                }
                #expect(count.calls >= 1)
                #expect(count.bytes >= 1_048_576)
            }
        }

        @Test(.hang)
        func `the bytes a call takes are in the count`() async {
            await #expect(processExitsWith: .success) {
                let before = try Memory.Allocation.Count.capture()
                let taken = UnsafeMutableRawPointer.allocate(byteCount: 1 << 20, alignment: 16)
                let count = try Memory.Allocation.Count.capture().since(before)
                unsafe taken.deallocate()
                #expect(count.calls >= 1)
                #expect(count.bytes >= 1_048_576)
            }
        }
    #endif
}
