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

        public func callAsFunction(
            _ options: Options,
            _ body: @escaping @Sendable () -> Void
        ) throws(Windows.Kernel.Thread.Error) -> Windows.Kernel.Thread.Handle {
            let name = options.name.map { Options.cut($0, to: .max) }
            let priority = options.priority
            let size = options.stack.map { Memory.Address.Count(UInt($0.size)) }
            guard name != nil || priority != nil else {
                return try Microsoft.Windows.`32`.Kernel.Thread.create(stack: size, body)
            }
            return try Microsoft.Windows.`32`.Kernel.Thread.create(stack: size) {
                do throws(Windows.Kernel.Thread.Error) {
                    if let name {
                        try Windows.Kernel.Thread.Description.set(name)
                    }
                } catch {
                }
                do throws(Windows.Kernel.Thread.Error) {
                    if let priority {
                        try Windows.Kernel.Thread.Priority.set(priority)
                    }
                } catch {
                }
                body()
            }
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) throws(Windows.Kernel.Thread.Error) -> Windows.Kernel.Thread.Handle {
            try self(Options(), value, body)
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ options: Options,
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) throws(Windows.Kernel.Thread.Error) -> Windows.Kernel.Thread.Handle {

            let cell = Ownership.Outgoing<T>(value)
            let token = cell.token()

            return try self(options) {
                let v = token.take()
                body(v)
            }
        }
    }
#endif
