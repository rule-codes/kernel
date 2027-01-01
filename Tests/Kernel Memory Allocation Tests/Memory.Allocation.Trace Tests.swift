#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Cardinal
    import Dispatch
    @testable import Kernel_Memory_Allocation
    import Path
    import Standard_Library_Extensions_Test_Support
    import Testing

    @inline(never)
    private func keep<T>(_ value: T) -> T { value }

    @inline(never)
    private func allocate(_ bytes: Int) {
        let block = unsafe keep(UnsafeMutableRawPointer.allocate(byteCount: bytes, alignment: 8))
        unsafe keep(block).deallocate()
    }

    @inline(never)
    private func tracedFiveTimes() {
        var done = 0
        while done < 5 {
            allocate(40)
            done += 1
        }
        _ = keep(5)
    }

    @inline(never)
    private func tracedShared() {
        allocate(56)
        _ = keep(1)
    }

    @inline(never)
    private func tracedFirstCaller() {
        var done = 0
        while done < 2 {
            tracedShared()
            done += 1
        }
        _ = keep(2)
    }

    @inline(never)
    private func tracedSecondCaller() {
        var done = 0
        while done < 3 {
            tracedShared()
            done += 1
        }
        _ = keep(3)
    }

    @inline(never)
    private func tracedOnAThread() {
        var done = 0
        while done < 7 {
            allocate(72)
            done += 1
        }
        _ = keep(7)
    }

    @inline(never)
    private func tracedOutside() {
        allocate(88)
        _ = keep(88)
    }

    @inline(never)
    private func tracedForFrame() {
        var done = 0
        while done < 5 {
            allocate(48)
            done += 1
        }
        _ = keep(48)
    }

    @inline(never)
    private func tracedForLoss() {
        var done = 0
        while done < 5 {
            allocate(96)
            done += 1
        }
        _ = keep(96)
    }

    @inline(never)
    private func tracedBetween() {
        var done = 0
        while done < 5 {
            allocate(104)
            done += 1
        }
        _ = keep(104)
    }

    @inline(never)
    private func tracedForCount() {
        var done = 0
        while done < 5 {
            allocate(112)
            done += 1
        }
        _ = keep(112)
    }

    @inline(never)
    private func tracedFoldedShared() {
        allocate(120)
        _ = keep(120)
    }

    @inline(never)
    private func tracedFoldedCaller() {
        var done = 0
        while done < 2 {
            tracedFoldedShared()
            done += 1
        }
        _ = keep(121)
    }

    private func counted() -> Memory.Allocation.Count {
        do {
            return try Memory.Allocation.Count.capture()
        } catch {
            return Memory.Allocation.Count()
        }
    }

    private func stacks(of name: String, in trace: Memory.Allocation.Trace) -> [Memory.Allocation.Trace.Stack] {
        trace.stacks.filter { stack in stack.frames.contains { $0.function?.contains(name) == true } }
    }

    private func calls(of name: String, in trace: Memory.Allocation.Trace) -> Cardinal {
        stacks(of: name, in: trace).reduce(Cardinal.zero) { $0.add.saturating($1.calls) }
    }

    @Suite
    struct `Memory.Allocation.Trace Tests` {
        @Test
        func `a function that allocates five times is named with five calls and their bytes`() throws {
            let trace = try Memory.Allocation.Trace.record { tracedFiveTimes() }
            #expect(calls(of: "tracedFiveTimes", in: trace) == Cardinal(5))
            #expect(stacks(of: "tracedFiveTimes", in: trace).reduce(Cardinal.zero) { $0.add.saturating($1.bytes) } == Cardinal(200))
            #expect(trace.lost == .zero)
        }

        @Test
        func `two callers of one function are told apart`() throws {
            let trace = try Memory.Allocation.Trace.record {
                tracedFirstCaller()
                tracedSecondCaller()
            }
            #expect(calls(of: "tracedShared", in: trace) == Cardinal(5))
            #expect(calls(of: "tracedFirstCaller", in: trace) == Cardinal(2))
            #expect(calls(of: "tracedSecondCaller", in: trace) == Cardinal(3))
        }

        @Test
        func `a frame says its module, its demangled function and the offset in it`() throws {
            let trace = try Memory.Allocation.Trace.record { tracedForFrame() }
            let frame = try #require(
                stacks(of: "tracedForFrame", in: trace).first?.frames
                    .first { $0.function?.contains("tracedForFrame") == true }
            )
            #expect(!frame.module.isEmpty)
            #expect(frame.symbol != frame.function)
            #expect(frame.offset > .zero)
            #if os(Linux)
                #expect(frame.file?.string.hasSuffix("Memory.Allocation.Trace Tests.swift") == true)
                #expect(frame.line != nil)
            #endif
        }

        @Test
        func `the folded form has a line per stack with the outermost function first and the calls last`() throws {
            let trace = try Memory.Allocation.Trace.record { tracedFoldedCaller() }
            let line = try #require(trace.folded.split(separator: "\n").first { $0.contains("tracedFoldedCaller") })
            #expect(line.hasSuffix(" 2"))
            let frames = line.split(separator: ";")
            let caller = try #require(frames.firstIndex { $0.contains("tracedFoldedCaller") })
            let shared = try #require(frames.firstIndex { $0.contains("tracedFoldedShared") })
            #expect(caller < shared)
        }

        @Test
        func `the folded form adds up the calls of stacks that read alike`() {
            func stack(_ function: String, offset: Cardinal, calls: Cardinal) -> Memory.Allocation.Trace.Stack {
                Memory.Allocation.Trace.Stack(
                    frames: [Memory.Allocation.Trace.Frame(module: function, symbol: function, offset: offset)],
                    calls: calls,
                    bytes: .zero
                )
            }
            let trace = Memory.Allocation.Trace(stacks: [
                stack("first", offset: .one, calls: Cardinal(2)),
                stack("second", offset: .one, calls: Cardinal(3)),
                stack("first", offset: Cardinal(2), calls: Cardinal(5)),
            ])
            #expect(trace.folded == "first 7\nsecond 3\n")
            let full = Memory.Allocation.Trace(stacks: [
                stack("first", offset: .one, calls: .max), stack("first", offset: Cardinal(2), calls: Cardinal(5)),
            ])
            #expect(full.folded == "first \(UInt.max)\nfirst 5\n")
        }

        @Test
        func `a frame without a name says its module and offset`() {
            typealias Frame = Memory.Allocation.Trace.Frame
            #expect(Frame(module: "/lib/libc.so", symbol: nil, offset: Cardinal(255)).description == "libc.so+0xff")
            #expect(Frame(module: "", symbol: nil, offset: .one).description == "?+0x1")
            #expect(Frame(module: "", symbol: "plain", offset: .one).description == "plain")
        }

        @Test
        func `calls from one place are one stack, the most calls first, then the most bytes, then the lowest address`() throws {
            let trace = try Memory.Allocation.Trace(
                calls: [
                    ([2], Cardinal.one), ([1], Cardinal.one), ([3], Cardinal(9)), ([4], Cardinal(5)), ([4], Cardinal(6)),
                ],
                frames: [1: Memory.Allocation.Trace.Frame(module: "", symbol: "one", offset: .zero)],
                lost: Cardinal(2)
            )
            #expect(trace.lost == Cardinal(2))
            #expect(trace.stacks.map(\.calls) == [Cardinal(2), .one, .one, .one])
            #expect(trace.stacks.map(\.bytes) == [Cardinal(11), Cardinal(9), .one, .one])
            #expect(trace.folded == "?+0x4 2\n?+0x3 1\none 1\n?+0x2 1\n")
        }

        @Test
        func `bytes that no count can hold end the trace`() {
            #expect(throws: Memory.Allocation.Trace.Error.exhausted) {
                _ = try Memory.Allocation.Trace(calls: [([1], .max), ([1], .one)], frames: [:], lost: .zero)
            }
        }

        #if os(macOS) || os(Linux)
            @Test(.hang)
            func `a recording inside a recording has its own calls, and the outer one has them too`() async {
                await #expect(processExitsWith: .success) {
                    var inner = Memory.Allocation.Trace()
                    var failure: Memory.Allocation.Trace.Error?
                    let outer = try Memory.Allocation.Trace.record {
                        tracedFirstCaller()
                        do throws(Memory.Allocation.Trace.Error) {
                            inner = try Memory.Allocation.Trace.record { tracedSecondCaller() }
                        } catch {
                            failure = error
                        }
                    }
                    #expect(failure == nil)
                    #expect(calls(of: "tracedShared", in: inner) == Cardinal(3))
                    #expect(calls(of: "tracedShared", in: outer) == Cardinal(5))
                    #expect(stacks(of: "demangled", in: outer).isEmpty)
                    #expect(stacks(of: "Trace.frames", in: outer).isEmpty)
                }
            }
        #endif

        @Test(.hang)
        func `the calls of several threads are recorded`() throws {
            let trace = try Memory.Allocation.Trace.record {
                let group = DispatchGroup()
                for index in 0..<4 {
                    DispatchQueue(label: "trace \(index)").async(group: group) { tracedOnAThread() }
                }
                group.wait()
            }
            #expect(calls(of: "tracedOnAThread", in: trace) == Cardinal(28))
        }

        @Test
        func `calls that find no room are counted as lost`() throws {
            let trace = try Memory.Allocation.Trace.record(capacity: Cardinal(2)) { tracedForLoss() }
            #expect(trace.stacks.reduce(Cardinal.zero) { $0.add.saturating($1.calls) } == Cardinal(2))
            #expect(trace.lost >= Cardinal(3))
        }

        @Test
        func `calls before and after a recording are not in it`() throws {
            tracedOutside()
            let trace = try Memory.Allocation.Trace.record { tracedBetween() }
            tracedOutside()
            #expect(calls(of: "tracedOutside", in: trace) == .zero)
        }

        #if os(macOS) || os(Linux)
            @Test(.hang)
            func `a seventeenth recording at once is refused and its body does not run`() async {
                await #expect(processExitsWith: .success) {
                    var depth = 0
                    var failure: Memory.Allocation.Trace.Error?
                    func nest() {
                        do throws(Memory.Allocation.Trace.Error) {
                            _ = try Memory.Allocation.Trace.record(capacity: .zero) {
                                depth += 1
                                if depth < 20 { nest() }
                            }
                        } catch {
                            failure = error
                        }
                    }
                    nest()
                    #expect(depth == 16)
                    #expect(failure == .exhausted)
                }
            }
        #endif

        #if os(macOS) || os(Linux)
            @Test(.hang)
            func `a recording changes no count`() async {
                await #expect(processExitsWith: .success) {
                    let plain = try Memory.Allocation.Count.capture()
                    tracedForCount()
                    let unrecorded = try Memory.Allocation.Count.capture().since(plain)
                    var recorded = Memory.Allocation.Count()
                    _ = try Memory.Allocation.Trace.record {
                        let before = counted()
                        tracedForCount()
                        recorded = counted().since(before)
                    }
                    #expect(recorded == unrecorded)
                }
            }
        #endif

    }

#else

    import Kernel_Memory_Allocation
    import Testing

    @Suite
    struct `Memory.Allocation.Trace Tests` {
        @Test
        func `a platform that cannot record says so and does not run the body`() {
            var ran = false
            #expect(throws: Memory.Allocation.Trace.Error.unavailable) {
                try Memory.Allocation.Trace.record { ran = true }
            }
            #expect(!ran)
        }
    }

#endif
