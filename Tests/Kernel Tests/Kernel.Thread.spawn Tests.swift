import Kernel
import Kernel_Test_Support
import Kernel_Thread
import Standard_Library_Extensions_Test_Support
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

    private final class Gate: Sendable {
        private let pipe: Kernel.Pipe.Descriptors

        init() throws { pipe = try POSIX.Kernel.Pipe.pipe() }

        func open() {
            [1 as UInt8].withUnsafeBytes { bytes in
                do { _ = try unsafe POSIX.Kernel.IO.Write.write(pipe.write, from: bytes) } catch {}
            }
        }

        @discardableResult
        func wait() -> Bool {
            var byte: UInt8 = 0
            return withUnsafeMutableBytes(of: &byte) { bytes in
                do { return try unsafe POSIX.Kernel.IO.Read.read(pipe.read, into: bytes) == 1 } catch { return false }
            }
        }
    }

    extension Kernel.Thread.Spawn.Test.Unit {
        @Test
        func `a checked join waits for the thread`() throws {
            let executed = Atomic<Int>(0)
            let plain = try Kernel.Thread.spawn { executed.add(1, ordering: .releasing) }
            let valued = try Kernel.Thread.spawn(41) { value in _ = executed.add(value, ordering: .releasing) }
            try plain.join(.checked)
            try valued.join(.checked)
            #expect(executed.load(ordering: .acquiring) == 42)
        }

        @Test
        func `a handle reference joins its thread once`() throws {
            let executed = Atomic<Bool>(false)
            let reference = Kernel.Thread.Handle.Reference(try Kernel.Thread.spawn { executed.store(true, ordering: .releasing) })
            try reference.join()
            #expect(executed.load(ordering: .acquiring) == true)
            #expect(throws: Kernel.Thread.Error.join(.ESRCH)) { try reference.join() }
        }

        @Test(.hang)
        func `a handle reference dropped without a join lets its thread go on`() throws {
            let gate = try Gate()
            let ended = try Gate()
            do {
                _ = Kernel.Thread.Handle.Reference(
                    try Kernel.Thread.spawn {
                        gate.wait()
                        ended.open()
                    }
                )
            }
            gate.open()
            #expect(ended.wait())
        }

        @Test(.hang)
        func `a thread that joins itself is refused`() throws {
            // SAFETY: a Mutex, not an actor: a kernel thread takes the handle out, once.
            let own = Mutex<Kernel.Thread.Handle?>(nil)
            // SAFETY: a Mutex, not an actor: a kernel thread writes the error, once.
            let refused = Mutex<Kernel.Thread.Error?>(nil)
            let ready = try Gate()
            let ended = try Gate()
            var handle: Kernel.Thread.Handle? = try Kernel.Thread.spawn {
                ready.wait()
                do throws(Kernel.Thread.Error) {
                    try own.withLock { $0.take() }?.join(.checked)
                } catch {
                    refused.withLock { $0 = error }
                }
                ended.open()
            }
            own.withLock { $0 = handle.take() }
            ready.open()
            ended.wait()
            #expect(refused.withLock { $0 } == .join(.EDEADLK))
        }
    }

#endif
