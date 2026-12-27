#if !os(Windows)
    import Kernel_Signal

    import ISO_9945_C_Library

    typealias Number = POSIX.Kernel.Signal.Number
    typealias Stream = POSIX.Kernel.Signal.Stream

    func say(_ line: String) {
        print(line)
        _ = fflush(nil)
    }

    func expect(_ condition: Bool, _ what: String) {
        guard !condition else { return }
        say("failed: \(what)")
        exit(1)
    }

    func send(_ signal: Number) {
        expect(kill(getpid(), signal.rawValue) == 0, "kill \(signal.rawValue)")
    }

    func handling(of signal: Number) throws(POSIX.Kernel.Signal.Error) -> String {
        switch try unsafe POSIX.Kernel.Signal.Action.get(signal: signal).handler {
        case .default: "default"

        case .ignore: "ignore"

        case .custom, .customInfo: "handled"
        }
    }

    func ignore(_ signal: Number) throws(POSIX.Kernel.Signal.Error) {
        try unsafe POSIX.Kernel.Signal.Action.set(
            signal: signal,
            unsafe POSIX.Kernel.Signal.Action.Configuration(handler: .ignore)
        )
    }

    #if canImport(Glibc)
        typealias Resource = __rlimit_resource
    #else
        typealias Resource = Int32
    #endif

    func limit(of resource: Resource, to current: rlim_t) -> rlim_t {
        var limits = rlimit()
        #if canImport(Glibc)
            let resource = __rlimit_resource_t(resource.rawValue)
        #endif
        expect(unsafe getrlimit(resource, &limits) == 0, "getrlimit")
        let former = limits.rlim_cur
        limits.rlim_cur = current
        expect(unsafe setrlimit(resource, &limits) == 0, "setrlimit")
        return former
    }

    func report(_ signal: Number?) {
        if let signal {
            say("returned \(signal.rawValue)")
        } else {
            say("returned none")
        }
    }

    func waiting() -> Task<Result<Number?, Stream.Error>, Never> {
        Task.immediate {
            do throws(Stream.Error) {
                return .success(try await POSIX.Kernel.Signal.Termination.wait())
            } catch {
                return .failure(error)
            }
        }
    }

    let catchable: [Number] = [
        .hangup, .interrupt, .quit, .illegal, .trap, .abort, .bus, .floatingPoint, .user1, .segmentation, .user2,
        .pipe, .alarm, .terminate, .child, .continue, .terminalStop, .terminalInput, .terminalOutput, .urgent,
        .cpuLimit, .fileLimit, .virtualAlarm, .profiling, .windowChange, .io,
    ]

    let watchdog = Task.detached {
        try await Task.sleep(for: .seconds(20))
        say("failed: timed out")
        exit(9)
    }

    let mode = CommandLine.arguments.dropFirst().first ?? "wait"

    switch mode {
    case "cancel":
        let task = waiting()
        task.cancel()
        let signal = try await task.value.get()
        report(signal)
        expect(signal == nil, "a cancelled wait returned a signal")

    case "each":
        for signal in catchable {
            let stream = try Stream([signal])
            var iterator = stream.makeAsyncIterator()
            send(signal)
            let received = await iterator.next()
            expect(received == signal, "signal \(signal.rawValue)")
        }

    case "overlap":
        let first = try Stream([.hangup, .user1])
        let second = try Stream([.user1, .user2])
        var one = first.makeAsyncIterator()
        var two = second.makeAsyncIterator()
        send(.hangup)
        send(.user1)
        send(.user2)
        var ofFirst: Swift.Set<Int32> = []
        var ofSecond: Swift.Set<Int32> = []
        for _ in 0..<2 {
            if let signal = await one.next() { ofFirst.insert(signal.rawValue) }
            if let signal = await two.next() { ofSecond.insert(signal.rawValue) }
        }
        expect(ofFirst == [Number.hangup.rawValue, Number.user1.rawValue], "the first stream got \(ofFirst)")
        expect(ofSecond == [Number.user1.rawValue, Number.user2.rawValue], "the second stream got \(ofSecond)")

    case "coalesce":
        let stream = try Stream([.user1, .user2])
        var iterator = stream.makeAsyncIterator()
        send(.user1)
        send(.user1)
        let witness = try Stream([.user2])
        var seen = witness.makeAsyncIterator()
        send(.user2)
        _ = await seen.next()
        var received: [Int32] = []
        for _ in 0..<2 {
            if let signal = await iterator.next() { received.append(signal.rawValue) }
        }
        expect(received.sorted() == [Number.user1.rawValue, Number.user2.rawValue].sorted(), "got \(received)")

    case "restore":
        try ignore(.user1)
        do {
            let first = try Stream([.user1])
            expect(try handling(of: .user1) == "handled", "the stream took no handling")
            do {
                let second = try Stream([.user1, .user2])
                _ = second.makeAsyncIterator()
            }
            expect(try handling(of: .user1) == "handled", "the handling went with a stream that another outlived")
            expect(try handling(of: .user2) == "default", "the handling of an unwanted signal stayed")
            _ = first.makeAsyncIterator()
        }
        expect(try handling(of: .user1) == "ignore", "the former handling is not back")

    case "cancel-waiting":
        try ignore(.user1)
        let stream = try Stream([.user1])
        let task = Task.immediate {
            var iterator = stream.makeAsyncIterator()
            return await iterator.next()
        }
        task.cancel()
        let signal = await task.value
        expect(signal == nil, "a cancelled wait returned a signal")
        expect(try handling(of: .user1) == "ignore", "the former handling is not back")
        var iterator = stream.makeAsyncIterator()
        let after = await iterator.next()
        expect(after == nil, "an ended stream returned a signal")

    case "uncatchable":
        for signal in [Number.kill, Number.stop] {
            do throws(Stream.Error) {
                _ = try Stream([.user1, signal])
                expect(false, "signal \(signal.rawValue) was accepted")
            } catch {
                expect(error == .uncatchable(signal), "wrong error \(error)")
            }
        }
        expect(try handling(of: .user1) == "default", "a refused stream took handling")

    case "refused":
        do throws(Stream.Error) {
            _ = try Stream([.user1, Number(rawValue: 1_000)])
            expect(false, "a signal that does not exist was accepted")
        } catch {
            guard case .action = error else {
                expect(false, "wrong error \(error)")
                break
            }
        }
        expect(try handling(of: .user1) == "default", "a refused stream took handling")

    case "no-descriptor":
        let limits = limit(of: RLIMIT_NOFILE, to: 0)
        do throws(Stream.Error) {
            _ = try Stream([.user1])
            expect(false, "a stream started without a pipe")
        } catch {
            guard case .pipe = error else {
                expect(false, "wrong error \(error)")
                break
            }
        }
        _ = limit(of: RLIMIT_NOFILE, to: limits)
        expect(try handling(of: .user1) == "default", "a refused stream took handling")

    case "no-thread":
        let limits = limit(of: RLIMIT_AS, to: 1)
        do throws(Stream.Error) {
            _ = try Stream([.user1])
            expect(false, "a stream started without a thread")
        } catch {
            _ = limit(of: RLIMIT_AS, to: limits)
            guard case .thread = error else {
                expect(false, "wrong error \(error)")
                break
            }
        }
        expect(try handling(of: .user1) == "default", "a refused stream took handling")

    default:
        let first = waiting()
        first.cancel()
        _ = try await first.value.get()
        let second = waiting()
        say("ready")
        let signal = try await second.value.get()
        report(signal)
        expect(signal != nil, "no signal")
    }
    watchdog.cancel()
    exit(0)
#endif
