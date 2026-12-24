#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)

    import Cardinal
    import Dispatch
    import Kernel_Memory_Allocation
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
        for _ in 0..<5 { allocate(40) }
        _ = keep(5)
    }

    @inline(never)
    private func tracedShared() {
        allocate(56)
        _ = keep(1)
    }

    @inline(never)
    private func tracedFirstCaller() {
        for _ in 0..<2 { tracedShared() }
        _ = keep(2)
    }

    @inline(never)
    private func tracedSecondCaller() {
        for _ in 0..<3 { tracedShared() }
        _ = keep(3)
    }

    @inline(never)
    private func tracedOnAThread() {
        for _ in 0..<7 { allocate(72) }
        _ = keep(7)
    }

    @inline(never)
    private func tracedOutside() {
        allocate(88)
        _ = keep(88)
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
        stacks(of: name, in: trace).reduce(.zero) { $0 + $1.calls }
    }

    private func shown(_ name: String, in trace: Memory.Allocation.Trace) -> String {
        stacks(of: name, in: trace)
            .map { stack in
                let frames = stack.frames.prefix(6).map { "\($0.description)+\(UInt($0.offset))" }
                return "\(UInt(stack.calls)) calls, \(UInt(stack.bytes)) bytes: \(frames.joined(separator: " < "))"
            }
            .joined(separator: " | ")
    }

    @Suite(.serialized)
    struct `Memory.Allocation.Trace Tests` {
        @Test
        func `a function that allocates five times is named with five calls and their bytes`() throws {
            let trace = try Memory.Allocation.Trace.record { tracedFiveTimes() }
            #expect(calls(of: "tracedFiveTimes", in: trace) == Cardinal(5), "\(shown("tracedFiveTimes", in: trace))")
            #expect(stacks(of: "tracedFiveTimes", in: trace).reduce(.zero) { $0 + $1.bytes } == Cardinal(200))
            #expect(trace.lost == .zero)
        }

        @Test
        func `two callers of one function are told apart`() throws {
            let trace = try Memory.Allocation.Trace.record {
                tracedFirstCaller()
                tracedSecondCaller()
            }
            #expect(calls(of: "tracedShared", in: trace) == Cardinal(5))
            #expect(calls(of: "tracedFirstCaller", in: trace) == Cardinal(2), "\(shown("tracedFirstCaller", in: trace))")
            #expect(calls(of: "tracedSecondCaller", in: trace) == Cardinal(3), "\(shown("tracedSecondCaller", in: trace))")
        }

        @Test
        func `a frame says its module, its demangled function and the offset in it`() throws {
            let trace = try Memory.Allocation.Trace.record { tracedFiveTimes() }
            let frame = try #require(
                stacks(of: "tracedFiveTimes", in: trace).first?.frames
                    .first { $0.function?.contains("tracedFiveTimes") == true }
            )
            #expect(!frame.module.isEmpty)
            #expect(frame.symbol != frame.function)
            #expect(frame.offset > .zero)
            #if os(Linux)
                #expect(frame.file?.hasSuffix("Memory.Allocation.Trace Tests.swift") == true)
                #expect(frame.line != nil)
            #endif
        }

        @Test
        func `the folded form has a line per stack with the outermost function first and the calls last`() throws {
            let trace = try Memory.Allocation.Trace.record { tracedFirstCaller() }
            let line = try #require(trace.folded.split(separator: "\n").first { $0.contains("tracedFirstCaller") })
            #expect(line.hasSuffix(" 2"))
            let frames = line.split(separator: ";")
            let caller = try #require(frames.firstIndex { $0.contains("tracedFirstCaller") })
            let shared = try #require(frames.firstIndex { $0.contains("tracedShared") })
            #expect(caller < shared)
        }

        @Test
        func `a recording inside a recording has its own calls, and the outer one has them too`() throws {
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

        @Test(.timeLimit(.minutes(1)))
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
            let trace = try Memory.Allocation.Trace.record(capacity: Cardinal(2)) { tracedFiveTimes() }
            #expect(trace.stacks.reduce(Cardinal.zero) { $0 + $1.calls } == Cardinal(2))
            #expect(trace.lost >= Cardinal(3))
        }

        @Test
        func `calls before and after a recording are not in it`() throws {
            tracedOutside()
            let trace = try Memory.Allocation.Trace.record { tracedFiveTimes() }
            tracedOutside()
            #expect(calls(of: "tracedOutside", in: trace) == .zero)
        }

        @Test
        func `a seventeenth recording at once is refused and its body does not run`() throws {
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

        @Test
        func `a recording changes no count`() throws {
            let plain = try Memory.Allocation.Count.capture()
            tracedFiveTimes()
            let unrecorded = try Memory.Allocation.Count.capture().since(plain)
            var recorded = Memory.Allocation.Count()
            _ = try Memory.Allocation.Trace.record {
                let before = counted()
                tracedFiveTimes()
                recorded = counted().since(before)
            }
            #expect(recorded == unrecorded)
        }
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
