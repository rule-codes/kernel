#if !os(Windows)
    import Kernel_Signal

    #if canImport(Darwin)
        import Darwin
    #elseif canImport(Glibc)
        import Glibc
    #elseif canImport(Musl)
        import Musl
    #endif

    func say(_ line: String) {
        print(line)
        _ = fflush(nil)
    }

    typealias Outcome = Result<POSIX.Kernel.Signal.Number?, POSIX.Kernel.Signal.Termination.Error>

    func waiting() -> Task<Outcome, Never> {
        Task {
            do throws(POSIX.Kernel.Signal.Termination.Error) {
                return .success(try await POSIX.Kernel.Signal.Termination.wait())
            } catch {
                return .failure(error)
            }
        }
    }

    func report(_ signal: POSIX.Kernel.Signal.Number?) {
        if let signal {
            say("returned \(signal.rawValue)")
        } else {
            say("returned none")
        }
    }

    let mode = CommandLine.arguments.dropFirst().first ?? "wait"

    switch mode {
    case "cancel":
        let task = waiting()
        task.cancel()
        let signal = try await task.value.get()
        report(signal)
        exit(signal == nil ? 0 : 1)

    default:
        let first = waiting()
        first.cancel()
        _ = try await first.value.get()
        say("ready")
        let signal = try await POSIX.Kernel.Signal.Termination.wait()
        report(signal)
        exit(signal == nil ? 1 : 0)
    }
#endif
