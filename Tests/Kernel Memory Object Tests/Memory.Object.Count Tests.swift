import Cardinal
import Kernel_Memory_Object
import Standard_Library_Extensions_Test_Support
import Testing

#if os(macOS) || os(Linux)
    import ISO_9945_C_Library
#endif

@Suite(.hang)
struct `Memory.Object.Count Tests` {}

extension `Memory.Object.Count Tests` {
    @Test
    func `the difference of two counts is taken of each number`() {
        let earlier = Memory.Object.Count(retains: 1, releases: 2, allocations: 3)
        let later = Memory.Object.Count(retains: 11, releases: 22, allocations: 33)
        #expect(later.since(earlier) == .init(retains: 10, releases: 20, allocations: 30))
        #expect(earlier.since(later) == .init())
    }
}

#if os(macOS) || os(Linux)
    private final class Instance {}

    @inline(never)
    private func keep(_ instance: Instance, _ amount: Int, in memory: UnsafeMutablePointer<Instance>) {
        var index = 0
        while index < amount {
            unsafe (memory + index).initialize(to: instance)
            index += 1
        }
    }

    @inline(never)
    private func make(_ amount: Int, in memory: UnsafeMutablePointer<Instance>) {
        var index = 0
        while index < amount {
            unsafe (memory + index).initialize(to: Instance())
            index += 1
        }
    }

    @inline(never)
    private func letGo(_ amount: Int, in memory: UnsafeMutablePointer<Instance>) {
        var index = 0
        while index < amount {
            unsafe (memory + index).deinitialize(count: 1)
            index += 1
        }
    }

    @inline(never)
    private func sum(_ amount: Int) -> Int {
        var total = 0
        var index = 0
        while index < amount {
            total &+= index
            index += 1
        }
        return total
    }

    @safe
    private struct Running {
        let identifier: pthread_t
    }

    private func start() -> Running {
        #if canImport(Darwin)
            var thread: pthread_t?
        #else
            var thread = pthread_t()
        #endif
        let created = unsafe pthread_create(
            &thread,
            nil,
            { _ in
                let memory = UnsafeMutablePointer<Instance>.allocate(capacity: 1001)
                unsafe make(1, in: memory)
                unsafe keep(memory[0], 1000, in: memory + 1)
                unsafe letGo(1001, in: memory)
                unsafe memory.deallocate()
                return nil
            },
            nil
        )
        precondition(created == 0)
        #if canImport(Darwin)
            guard let thread = unsafe thread else { preconditionFailure("a created thread has an identifier") }
            return unsafe Running(identifier: thread)
        #else
            return Running(identifier: thread)
        #endif
    }

    private func join(_ thread: Running) {
        #if canImport(Darwin)
            unsafe pthread_join(thread.identifier, nil)
        #else
            pthread_join(thread.identifier, nil)
        #endif
    }

    private func count(_ body: () -> Void) throws(Memory.Object.Count.Error) -> Memory.Object.Count {
        let start = try Memory.Object.Count.capture()
        body()
        return try Memory.Object.Count.capture().since(start)
    }

    private func isHooked() -> Bool? {
        let name = "_swift_enableSwizzlingOfAllocationAndRefCountingFunctions_forInstrumentsOnly"
        guard let program = unsafe dlopen(nil, RTLD_NOW), let symbol = unsafe dlsym(program, name) else { return nil }
        return unsafe symbol.load(as: Bool.self)
    }

    private func entry(_ name: Swift.String) -> UnsafeMutableRawPointer? {
        guard let program = unsafe dlopen(nil, RTLD_NOW) else { return nil }
        return unsafe dlsym(program, name)
    }

    extension `Memory.Object.Count Tests` {
        @Test
        func `references kept or let go several at once, or tried, are each counted`() async {
            await #expect(processExitsWith: .success) {
                typealias Keep = @convention(c) (UnsafeMutableRawPointer, UInt32) -> UnsafeMutableRawPointer?
                typealias LetGo = @convention(c) (UnsafeMutableRawPointer, UInt32) -> Void
                typealias Attempt = @convention(c) (UnsafeMutableRawPointer) -> UnsafeMutableRawPointer?
                let keep = unsafe withUnsafeBytes(of: try #require(entry("swift_retain_n"))) { unsafe $0.load(as: Keep.self) }
                let letGo = unsafe withUnsafeBytes(of: try #require(entry("swift_release_n"))) { unsafe $0.load(as: LetGo.self) }
                let attempt = unsafe withUnsafeBytes(of: try #require(entry("swift_tryRetain"))) { unsafe $0.load(as: Attempt.self) }
                let shared = Instance()
                try withExtendedLifetime(shared) {
                    let object = unsafe Unmanaged.passUnretained(shared).toOpaque()
                    let kept = try count { _ = unsafe keep(object, 3) }
                    let tried = try count { _ = unsafe attempt(object) }
                    let released = try count { unsafe letGo(object, 4) }
                    #expect(kept == .init(retains: 3))
                    #expect(tried == .init(retains: 1))
                    #expect(released == .init(releases: 4))
                }
            }
        }

        @Test
        func `each reference kept is one retain and each let go is one release`() async {
            await #expect(processExitsWith: .success) {
                let memory = UnsafeMutablePointer<Instance>.allocate(capacity: 1000)
                let shared = Instance()
                let kept = try count { unsafe keep(shared, 1000, in: memory) }
                let released = try count { unsafe letGo(1000, in: memory) }
                #expect(kept == .init(retains: 1000))
                #expect(released == .init(releases: 1000))
            }
        }

        @Test
        func `each object made is one allocation`() async {
            await #expect(processExitsWith: .success) {
                let memory = UnsafeMutablePointer<Instance>.allocate(capacity: 1000)
                let made = try count { unsafe make(1000, in: memory) }
                #expect(made == .init(allocations: 1000))
            }
        }

        @Test
        func `code on plain integers counts nothing`() async {
            await #expect(processExitsWith: .success) {
                var total = 0
                let counted = try count { total = sum(1000) }
                #expect(counted == .init())
                #expect(total == 499_500)
            }
        }

        @Test
        func `two threads count together`() async {
            await #expect(processExitsWith: .success) {
                let counted = try count {
                    let threads = [start(), start()]
                    for thread in threads { join(thread) }
                }
                #expect(counted.retains.rawValue >= 2000 && counted.retains.rawValue < 2100)
                #expect(counted.releases.rawValue >= 2000 && counted.releases.rawValue < 2100)
                #expect(counted.allocations.rawValue >= 2 && counted.allocations.rawValue < 100)
            }
        }
    }

    extension `Memory.Object.Count Tests` {
        @Test
        func `nothing is hooked until a count is asked for`() async {
            await #expect(processExitsWith: .success) {
                #expect(isHooked() == false)
                _ = try Memory.Object.Count.capture()
                #expect(isHooked() == true)
            }
        }
    }
#else
    extension `Memory.Object.Count Tests` {
        @Test
        func `a platform whose runtime cannot count says so`() {
            #expect(throws: Memory.Object.Count.Error.unavailable) { try Memory.Object.Count.capture() }
        }
    }
#endif
