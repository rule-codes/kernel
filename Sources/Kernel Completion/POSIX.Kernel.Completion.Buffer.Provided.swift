#if !os(Windows)
    import Memory
    public import Tagged

    extension POSIX.Kernel.Completion.Buffer {

        public struct Provided: ~Copyable, Sendable {

            internal let ring: Supply.Ring

            public let index: Index

            internal let length: UInt32

            deinit {
                ring.recycle(index)
            }
        }
    }

    extension POSIX.Kernel.Completion.Buffer.Provided {

        public typealias Index = Tagged<POSIX.Kernel.Completion.Buffer.Provided, UInt16>
    }

    extension POSIX.Kernel.Completion.Buffer.Provided {

        public var count: Int { Int(length) }

        public var span: Swift.Span<Byte> {
            @_lifetime(borrow self)
            borrowing get {
                // SAFETY: the kernel chose `index` from this supply, so the buffer lies inside the supply's memory,
                // which the ring keeps alive while this value holds it.
                let start = unsafe UnsafeRawPointer(unchecked: ring.base)
                    .advanced(by: Int(index.underlying) * Int(ring.length))
                    .assumingMemoryBound(to: Byte.self)
                let span = unsafe Swift.Span<Byte>(_unsafeStart: start, count: Int(length))
                return unsafe _overrideLifetime(span, borrowing: self)
            }
        }
    }
#endif
