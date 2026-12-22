import Kernel
import Kernel_Test_Support
import Kernel_Thread
import Synchronization
import Testing

extension Kernel.Thread.Spawn {
    enum Test {
        @Suite(.serialized) struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension Kernel.Thread.Spawn.Test.Unit {
    @Test
    func `spawn creates thread that executes body`() throws {
        let executed = Atomic<Bool>(false)
        let handle = try Kernel.Thread.spawn {
            executed.store(true, ordering: .releasing)
        }
        try handle.join()
        #expect(executed.load(ordering: .acquiring) == true)
    }

    @Test
    func `spawn with value transfers ownership`() throws {
        let receivedValue = Atomic<Int>(0)
        let handle = try Kernel.Thread.spawn(42) { value in
            receivedValue.store(value, ordering: .releasing)
        }
        try handle.join()
        #expect(receivedValue.load(ordering: .acquiring) == 42)
    }

    @Test
    func `Handle.join waits for thread completion`() throws {
        let completed = Atomic<Bool>(false)
        let handle = try Kernel.Thread.spawn {

            for _ in 0..<1000 {
                _ = 1 + 1
            }
            completed.store(true, ordering: .releasing)
        }

        try handle.join()
        #expect(completed.load(ordering: .acquiring) == true)
    }

    @Test
    func `Handle.isCurrent returns false from main thread`() throws {
        let handle = try Kernel.Thread.spawn {

        }

        #expect(handle.isCurrent == false)

        try handle.join()
    }
}
#if !os(Windows)

    extension Kernel.Thread.Spawn.Test.Unit {
        @Test
        func `a trapped spawn runs its body and joins`() throws {
            let executed = Atomic<Int>(0)
            let plain = Kernel.Thread.trap { executed.add(1, ordering: .releasing) }
            let valued = Kernel.Thread.trap(41) { value in _ = executed.add(value, ordering: .releasing) }
            try plain.join(.checked)
            try valued.join(.checked)
            #expect(executed.load(ordering: .acquiring) == 42)
        }

        @Test
        func `a handle reference joins its thread once`() throws {
            let executed = Atomic<Bool>(false)
            let reference = Kernel.Thread.Handle.Reference(Kernel.Thread.trap { executed.store(true, ordering: .releasing) })
            try reference.join()
            #expect(executed.load(ordering: .acquiring) == true)
        }
    }

#endif
