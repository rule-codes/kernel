#if os(Windows)
    extension Windows.Kernel.Thread {

        public struct Spawn: Sendable {
            @usableFromInline
            init() {}
        }

        public static var spawn: Spawn { Spawn() }
    }

    extension Windows.Kernel.Thread.Spawn {

        @inlinable
        public func callAsFunction(
            _ body: @escaping @Sendable () -> Void
        ) throws(Windows.Kernel.Thread.Error) -> Windows.Kernel.Thread.Handle {
            try Windows.Kernel.Thread.create(body)
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) throws(Windows.Kernel.Thread.Error) -> Windows.Kernel.Thread.Handle {

            let cell = Ownership.Outgoing<T>(value)
            let token = cell.token()

            return try self {
                let v = token.take()
                body(v)
            }
        }
    }
#endif
