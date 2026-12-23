#if !os(Windows)
    extension POSIX.Kernel.Thread {

        public struct Trap: Sendable {
            @usableFromInline
            init() {}
        }

        public static var trap: Trap { Trap() }
    }

    extension POSIX.Kernel.Thread.Trap {

        @inlinable
        public func callAsFunction(
            _ body: @escaping @Sendable () -> Void
        ) -> POSIX.Kernel.Thread.Handle {
            do throws(POSIX.Kernel.Thread.Error) { return try POSIX.Kernel.Thread.spawn(body) } catch {
                preconditionFailure(error.description)
            }
        }

        @inlinable
        public func callAsFunction(
            _ options: POSIX.Kernel.Thread.Spawn.Options,
            _ body: @escaping @Sendable () -> Void
        ) -> POSIX.Kernel.Thread.Handle {
            do throws(POSIX.Kernel.Thread.Error) { return try POSIX.Kernel.Thread.spawn(options, body) } catch {
                preconditionFailure(error.description)
            }
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) -> POSIX.Kernel.Thread.Handle {
            do throws(POSIX.Kernel.Thread.Error) { return try POSIX.Kernel.Thread.spawn(value, body) } catch {
                preconditionFailure(error.description)
            }
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ options: POSIX.Kernel.Thread.Spawn.Options,
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) -> POSIX.Kernel.Thread.Handle {
            do throws(POSIX.Kernel.Thread.Error) { return try POSIX.Kernel.Thread.spawn(options, value, body) } catch {
                preconditionFailure(error.description)
            }
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Thread.Trap: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Thread.Trap: Swift.Hashable {}
#endif
