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
                // swift-linter:disable:next fatal error outside tests
                // REASON: `trap` is the spelling of `spawn` that stops the process when no thread can be made.
                fatalError(error.description)
            }
        }

        @inlinable
        public func callAsFunction<T: ~Copyable>(
            _ value: consuming sending T,
            _ body: @escaping @Sendable (consuming T) -> Void
        ) -> POSIX.Kernel.Thread.Handle {
            do throws(POSIX.Kernel.Thread.Error) { return try POSIX.Kernel.Thread.spawn(value, body) } catch {
                // swift-linter:disable:next fatal error outside tests
                // REASON: `trap` is the spelling of `spawn` that stops the process when no thread can be made.
                fatalError(error.description)
            }
        }
    }
#endif
