#if !os(Windows)
    extension POSIX.Kernel.Thread {

        public struct Spawn: Sendable {
            @usableFromInline
            init() {}
        }

        public static var spawn: Spawn { Spawn() }
    }

    extension POSIX.Kernel.Thread.Spawn {

        @inlinable
        public func callAsFunction(
            _ body: @escaping @Sendable () -> Void
        ) throws(POSIX.Kernel.Thread.Error) -> POSIX.Kernel.Thread.Handle {
            try POSIX.Kernel.Thread.create(.init(), body)
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) throws(POSIX.Kernel.Thread.Error) -> POSIX.Kernel.Thread.Handle {

            let cell = Ownership.Outgoing<T>(value)
            let token = cell.token()

            return try self {
                let v = token.take()
                body(v)
            }
        }
    }
#endif
