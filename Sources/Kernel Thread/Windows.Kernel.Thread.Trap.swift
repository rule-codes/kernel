#if os(Windows)
    extension Windows.Kernel.Thread {

        public struct Trap: Sendable {
            @usableFromInline
            init() {}
        }

        public static var trap: Trap { Trap() }
    }

    extension Windows.Kernel.Thread.Trap {

        @inlinable
        public func callAsFunction(
            _ body: @escaping @Sendable () -> Void
        ) -> Windows.Kernel.Thread.Handle {
            do throws(Windows.Kernel.Thread.Error) { return try Windows.Kernel.Thread.spawn(body) } catch {
                preconditionFailure(error.description)
            }
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) -> Windows.Kernel.Thread.Handle {
            do throws(Windows.Kernel.Thread.Error) { return try Windows.Kernel.Thread.spawn(value, body) } catch {
                preconditionFailure(error.description)
            }
        }
    }
#endif
