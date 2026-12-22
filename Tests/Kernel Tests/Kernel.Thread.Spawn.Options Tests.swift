import Kernel
import Kernel_Test_Support
import Synchronization
import Testing

@testable import Kernel_Thread

#if os(Windows)
    @testable import Windows_Kernel_Thread
#endif

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    import Darwin
#elseif os(Linux)
    import Glibc

    @_silgen_name("pthread_getattr_np")
    func attributes(_ thread: pthread_t, _ attributes: UnsafeMutablePointer<pthread_attr_t>) -> Int32
#elseif os(Windows)
    import WinSDK
#endif

extension Kernel.Thread.Spawn.Options {
    enum Test {
        @Suite(.serialized) struct Unit {}
        @Suite struct `Edge Case` {}
        @Suite struct Integration {}
        @Suite(.serialized) struct Performance {}
    }
}

extension Kernel.Thread.Spawn.Options.Test {

    static func name() -> Swift.String? {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            do throws(Apple.Darwin.Kernel.Thread.Name.Error) {
                return try Apple.Darwin.Kernel.Thread.current {
                    (thread: borrowing Apple.Darwin.Kernel.Thread.Current) throws(Apple.Darwin.Kernel.Thread.Name.Error) in
                    try thread.name().rawValue
                }
            } catch {
                return nil
            }
        #elseif os(Linux)
            do throws(Linux.Kernel.Thread.Name.Error) {
                return try Linux.Kernel.Thread.Name.current().description
            } catch {
                return nil
            }
        #elseif os(Windows)
            do throws(Windows.Kernel.Thread.Error) {
                return try Windows.Kernel.Thread.Description.get()
            } catch {
                return nil
            }
        #else
            return nil
        #endif
    }

    static func stack() -> Int {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            return unsafe pthread_get_stacksize_np(pthread_self())
        #elseif os(Linux)
            var attributes = pthread_attr_t()
            guard unsafe Kernel_Tests.attributes(pthread_self(), &attributes) == 0 else { return 0 }
            defer { _ = unsafe pthread_attr_destroy(&attributes) }
            var size = 0
            guard unsafe pthread_attr_getstacksize(&attributes, &size) == 0 else { return 0 }
            return size
        #elseif os(Windows)
            var low: ULONG_PTR = 0
            var high: ULONG_PTR = 0
            unsafe GetCurrentThreadStackLimits(&low, &high)
            return Int(high - low)
        #else
            return 0
        #endif
    }

    static func spawn(_ options: Kernel.Thread.Spawn.Options) throws(Kernel.Thread.Error) -> (name: Swift.String?, stack: Int) {
        // SAFETY: a Mutex, not an actor: these fields change together in one step with no await inside; no atomic holds them.
        let result = Mutex<(name: Swift.String?, stack: Int)>((nil, 0))
        let handle = try Kernel.Thread.spawn(options) {
            let observed = (name: name(), stack: stack())
            result.withLock { $0 = observed }
        }
        try handle.join()
        return result.withLock { $0 }
    }
}

extension Kernel.Thread.Spawn.Options.Test.Unit {

    @Test
    func `a spawned thread reads back its own name`() throws {
        let observed = try Kernel.Thread.Spawn.Options.Test.spawn(.init(name: "kernel-worker"))
        #expect(observed.name == "kernel-worker")
    }

    @Test
    func `a spawned thread has at least the stack size asked`() throws {
        let size = 4 << 20
        let observed = try Kernel.Thread.Spawn.Options.Test.spawn(.init(stack: .init(size: Cardinal(UInt(size)))))
        #expect(observed.stack >= size)
    }

    @Test
    func `spawn with options and a value transfers ownership`() throws {
        let received = Atomic<Int>(0)
        let handle = try Kernel.Thread.spawn(.init(name: "value"), 42) { value in
            received.store(value, ordering: .releasing)
        }
        try handle.join()
        #expect(received.load(ordering: .acquiring) == 42)
    }
}

extension Kernel.Thread.Spawn.Options.Test.`Edge Case` {

    @Test
    func `a name over the limit is cut at a character boundary`() {
        #expect(Kernel.Thread.Spawn.Options.cut("abcdefghijklmnopq", to: 15) == "abcdefghijklmno")
        #expect(Kernel.Thread.Spawn.Options.cut("abcdefghijklmné", to: 15) == "abcdefghijklmn")
        #expect(Kernel.Thread.Spawn.Options.cut("ab\u{0}cd", to: 15) == "ab")
    }

    #if os(Linux)
        @Test
        func `a spawned thread with a long name reads back its cut name`() throws {
            let observed = try Kernel.Thread.Spawn.Options.Test.spawn(.init(name: "executor-workeé1"))
            #expect(observed.name == "executor-worke")
        }
    #endif
}
