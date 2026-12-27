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

        public func callAsFunction(
            _ options: Options,
            _ body: @escaping @Sendable () -> Void
        ) throws(POSIX.Kernel.Thread.Error) -> POSIX.Kernel.Thread.Handle {
            guard let name = options.name else {
                return try POSIX.Kernel.Thread.create(options.attributes, body)
            }
            let label = Label(name)
            return try POSIX.Kernel.Thread.create(options.attributes) {
                label.apply()
                body()
            }
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) throws(POSIX.Kernel.Thread.Error) -> POSIX.Kernel.Thread.Handle {
            try self(Options(), value, body)
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ options: Options,
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) throws(POSIX.Kernel.Thread.Error) -> POSIX.Kernel.Thread.Handle {

            let cell = Ownership.Outgoing<T>(value)
            let token = cell.token()

            return try self(options) {
                guard let v = token.take() else { return }
                body(v)
            }
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Thread.Spawn: Swift.Equatable {}
#endif
#if (!os(Windows))
    extension POSIX.Kernel.Thread.Spawn: Swift.Hashable {}
#endif
