#if !os(Windows)
    import Memory
    public import Tagged

    extension POSIX.Kernel.Completion.Buffer {

        public struct Provided: ~Copyable, Sendable {

            internal let ring: Supply.Ring

            public let index: Index

            public let count: Int

            deinit {
                ring.recycle(index)
            }
        }
    }

    extension POSIX.Kernel.Completion.Buffer.Provided {

        public typealias Index = Tagged<POSIX.Kernel.Completion.Buffer.Provided, UInt16>
    }

    extension POSIX.Kernel.Completion.Buffer.Provided {

        public var span: Swift.Span<Byte> {
            @_lifetime(borrow self)
            borrowing get {
                // SAFETY: the kernel chose `index` from this supply, so the buffer lies inside the supply's memory,
                // which the ring keeps alive while this value holds it.
                let start = unsafe UnsafeRawPointer(ring.base)
                    .advanced(by: Int(index.underlying) * Int(bitPattern: ring.size))
                    .assumingMemoryBound(to: Byte.self)
                let span = unsafe Swift.Span<Byte>(_unsafeStart: start, count: count)
                return unsafe _overrideLifetime(span, borrowing: self)
            }
        }
    }
#endif
