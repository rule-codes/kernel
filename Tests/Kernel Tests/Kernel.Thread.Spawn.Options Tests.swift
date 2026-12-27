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
            let observed = (name: Kernel.Thread.Test.name(), stack: stack())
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
        #expect(Kernel.Thread.Spawn.Options.cut("ab", to: 0).isEmpty)
        #expect(Kernel.Thread.Spawn.Options.cut("ab", to: -5).isEmpty)
    }

    #if os(Linux)
        @Test
        func `a spawned thread with a long name reads back its cut name`() throws {
            let observed = try Kernel.Thread.Spawn.Options.Test.spawn(.init(name: "executor-workeé1"))
            #expect(observed.name == "executor-worke")
        }
    #endif
}

extension Kernel.Thread.Spawn.Options.Test.Unit {

    @Test
    func `a spawn with and without a value applies its options`() throws {
        let size = 4 << 20
        let options = Kernel.Thread.Spawn.Options(name: "optioned", stack: .init(size: Cardinal(UInt(size))))
        // SAFETY: a Mutex, not an actor: these fields change together in one step with no await inside; no atomic holds them.
        let plain = Mutex<(name: Swift.String?, stack: Int)>((nil, 0))
        // SAFETY: a Mutex, not an actor: these fields change together in one step with no await inside; no atomic holds them.
        let valued = Mutex<(name: Swift.String?, value: Int)>((nil, 0))
        let first = try Kernel.Thread.spawn(options) {
            let observed = (name: Kernel.Thread.Test.name(), stack: Kernel.Thread.Spawn.Options.Test.stack())
            plain.withLock { $0 = observed }
        }
        let second = try Kernel.Thread.spawn(options, 42) { value in
            let observed = (name: Kernel.Thread.Test.name(), value: value)
            valued.withLock { $0 = observed }
        }
        try first.join()
        try second.join()
        #expect(plain.withLock { $0.name } == "optioned")
        #expect(plain.withLock { $0.stack } >= size)
        #expect(valued.withLock { $0.name } == "optioned")
        #expect(valued.withLock { $0.value } == 42)
    }

    @Test
    func `numbered options add their position to the name and keep the rest`() {
        let options = Kernel.Thread.Spawn.Options(name: "worker", stack: .init(size: 1_048_576))
        #expect(options.numbered(3).name == "worker-3")
        #expect(options.numbered(3).stack == options.stack)
        #expect(Kernel.Thread.Spawn.Options().numbered(3).name == nil)
    }
}

extension Kernel.Thread.Spawn.Options.Test.`Edge Case` {

    @Test
    func `a numbered name stops at a terminator and keeps its number`() {
        #expect(Kernel.Thread.Spawn.Options(name: "ab\u{0}cd").numbered(1).name == "ab-1")
    }

    #if !os(Windows)
        @Test
        func `a long numbered name is cut at a character and keeps its number`() {
            let limit = Kernel.Thread.Spawn.Label.limit
            let long = Swift.String(repeating: "a", count: limit - 4) + "é" + Swift.String(repeating: "b", count: limit)
            let name = Kernel.Thread.Spawn.Options(name: long).numbered(12).name
            #expect(name == Swift.String(repeating: "a", count: limit - 4) + "-12")
        }
    #endif
}
