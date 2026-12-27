#if os(Linux)

    import ISO_9945_C_Library
    @_spi(Syscall) public import Kernel

    extension POSIX.Kernel.Descriptor {

        public enum Test {}
    }

    extension POSIX.Kernel.Descriptor.Test {

        public static func numbers(of kind: Swift.String) -> [Int32] {
            (0..<1024).filter { descriptor in
                var buffer = [CChar](repeating: 0, count: 64)
                let count = unsafe readlink("/proc/self/fd/\(descriptor)", &buffer, buffer.count)
                let name = Swift.String(decoding: buffer.prefix(max(0, count)).map { UInt8(bitPattern: $0) }, as: UTF8.self)
                return name == "anon_inode:[\(kind)]"
            }
        }

        package static func failure<Failure: Swift.Error>(free count: Int, _ body: () throws(Failure) -> Void) -> Failure? {
            for _ in 0..<20 {
                leave(free: count)
                do throws(Failure) { try body() } catch { return error }
            }
            return nil
        }

        private static func leave(free count: Int) {
            limit { $0.rlim_max }
            let held = (0..<count + 1).map { _ in unsafe open("/dev/null", O_RDONLY) }
            for descriptor in held { _ = close(descriptor) }
            let last = held.max() ?? 0
            limit { _ in rlim_t(last) }
        }

        private static func limit(_ current: (rlimit) -> rlim_t) {
            var limit = rlimit()
            _ = unsafe getrlimit(__rlimit_resource_t(RLIMIT_NOFILE.rawValue), &limit)
            limit.rlim_cur = current(limit)
            _ = unsafe setrlimit(__rlimit_resource_t(RLIMIT_NOFILE.rawValue), &limit)
        }

        public static func replace(_ descriptor: Int32) {
            let null = unsafe open("/dev/null", O_RDWR)
            _ = dup2(null, descriptor)
            _ = close(null)
        }

        public static func pipe() -> (read: Int32, write: Int32) {
            var ends: [Int32] = [-1, -1]
            _ = unsafe ISO_9945_C_Library.pipe(&ends)
            return (ends[0], ends[1])
        }

        public static func pair() -> (first: Int32, second: Int32) {
            var ends: [Int32] = [-1, -1]
            _ = unsafe socketpair(AF_UNIX, Int32(SOCK_STREAM.rawValue), 0, &ends)
            return (ends[0], ends[1])
        }

        public static func urge(_ descriptor: Int32) {
            var byte: UInt8 = 1
            _ = unsafe send(descriptor, &byte, 1, Int32(MSG_OOB))
        }

        public static func count(_ descriptor: Int32) {
            var one: UInt64 = 1
            _ = unsafe write(descriptor, &one, 8)
        }

        public static func shut(_ descriptor: Int32) {
            _ = close(descriptor)
        }

        public static func interrupted(_ body: () throws -> Void) rethrows {
            var action = sigaction()
            unsafe action.__sigaction_handler.sa_handler = { _ in }
            _ = unsafe sigaction(SIGUSR1, &action, nil)

            var signals = sigset_t()
            _ = unsafe sigemptyset(&signals)
            _ = unsafe sigaddset(&signals, SIGUSR1)
            _ = unsafe pthread_sigmask(SIG_UNBLOCK, &signals, nil)

            let running = Flag()
            let target = pthread_self()
            let signaller = Task.detached {
                while running.isSet {
                    _ = pthread_kill(target, SIGUSR1)
                    _ = usleep(1000)
                }
            }
            defer {
                running.clear()
                signaller.cancel()
            }
            try body()
        }
    }
#endif
