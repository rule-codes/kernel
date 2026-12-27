import Kernel
import Kernel_Test_Support
import Kernel_Thread
import Synchronization
import Testing

private final class Box: Sendable {
    let number: Int
    init(_ number: Int) { self.number = number }
}

private final class Last: Sendable {
    let local: Kernel.Thread.Local<Last>
    let seen: @Sendable (Bool) -> Void
    init(_ local: Kernel.Thread.Local<Last>, _ seen: @escaping @Sendable (Bool) -> Void) {
        self.local = local
        self.seen = seen
    }
    deinit { seen(local.value == nil) }
}

@Suite struct `Local Tests` {
    @Suite struct Unit {}
}

extension `Local Tests`.Unit {

    @Test
    func `a new slot holds nothing`() throws {
        let local = try Kernel.Thread.Local<Box>()
        #expect(local.value == nil)
    }

    @Test
    func `a slot gives back what this thread set`() throws {
        let local = try Kernel.Thread.Local<Box>()
        local.value = Box(7)
        #expect(local.value?.number == 7)
        local.value = Box(8)
        #expect(local.value?.number == 8)
        local.value = nil
        #expect(local.value == nil)
    }

    @Test
    func `another thread does not see this thread's value`() throws {
        let local = try Kernel.Thread.Local<Box>()
        local.value = Box(1)
        let seen = Atomic<Int>(-1)
        let handle = try Kernel.Thread.spawn {
            seen.store(local.value?.number ?? 0, ordering: .releasing)
            local.value = Box(2)
        }
        try handle.join()
        #expect(seen.load(ordering: .acquiring) == 0)
        #expect(local.value?.number == 1)
        local.value = nil
    }

    @Test
    func `a value that reads its slot while it ends finds the new one`() throws {
        let local = try Kernel.Thread.Local<Last>()
        let empty = Atomic<Bool>(false)
        local.value = Last(local) { empty.store($0, ordering: .releasing) }
        local.value = nil
        #expect(empty.load(ordering: .acquiring) == true)
    }
}
