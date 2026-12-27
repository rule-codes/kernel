#if !os(Windows)
    public import Memory

    extension POSIX.Kernel.Completion.Buffer {

        public struct Registered: ~Copyable, Sendable {

            @usableFromInline
            internal var pool: Memory.Allocator<Memory.Heap>.Pool

            public let size: Memory.Address.Count

            @usableFromInline
            internal let end: @Sendable (consuming Memory.Allocator<Memory.Heap>.Pool) -> Void

            package init(
                pool: consuming Memory.Allocator<Memory.Heap>.Pool,
                size: Memory.Address.Count,
                end: @escaping @Sendable (consuming Memory.Allocator<Memory.Heap>.Pool) -> Void
            ) {
                self.pool = pool
                self.size = size
                self.end = end
            }

            deinit {
                end(pool)
            }
        }
    }

    extension POSIX.Kernel.Completion.Buffer.Registered {

        public typealias Slot = Index<Memory.Pool.Slot>
    }

    extension POSIX.Kernel.Completion.Buffer.Registered: Memory.Pool.`Protocol` {

        @inlinable
        public var capacity: Memory.Pool.Count { pool.capacity }

        @inlinable
        public mutating func allocate() throws(Memory.Pool.Error) -> Slot {
            try pool.allocate()
        }

        @inlinable
        public mutating func deallocate(at slot: Slot) throws(Memory.Pool.Error) {
            try pool.deallocate(at: slot)
        }

        @inlinable
        @unsafe
        public func pointer(at slot: Slot) -> UnsafeMutableRawPointer {
            unsafe pool.pointer(at: slot)
        }
    }

    extension POSIX.Kernel.Completion.Buffer.Registered {

        @inlinable
        @_lifetime(borrow self)
        public borrowing func span(at slot: Slot) throws(POSIX.Kernel.Completion.Error) -> Swift.Span<Byte> {
            guard slot < capacity else { throw .invalidSlot }
            let span = unsafe Swift.Span<Byte>(
                _unsafeStart: pool.pointer(at: slot).assumingMemoryBound(to: Byte.self),
                count: Int(bitPattern: size)
            )
            return unsafe _overrideLifetime(span, borrowing: self)
        }

        @inlinable
        @_lifetime(&self)
        public mutating func mutableSpan(at slot: Slot) throws(POSIX.Kernel.Completion.Error) -> Span<Byte>.Mutable {
            guard slot < capacity else { throw .invalidSlot }
            let span = unsafe Span<Byte>.Mutable(
                _unsafeStart: pool.pointer(at: slot).assumingMemoryBound(to: Byte.self),
                count: Int(bitPattern: size)
            )
            return unsafe _overrideLifetime(span, mutating: &self)
        }
    }

    extension POSIX.Kernel.Completion {

        public func register(
            slots count: Memory.Pool.Count,
            size: Memory.Address.Count
        ) throws(Error) -> Buffer.Registered {
            let page: Memory.Alignment
            do throws(Memory.Alignment.Error) {
                page = try Memory.Page.size.alignment
            } catch {
                throw .platform(.EINVAL)
            }
            guard Int(bitPattern: size) >= 0, Int(bitPattern: count) >= 0 else {
                throw .platform(.EINVAL)
            }
            let stride = page.align(up: UInt(bitPattern: Int(bitPattern: size)))
            let (bytes, overflow) = stride.multipliedReportingOverflow(by: UInt(bitPattern: Int(bitPattern: count)))
            guard !overflow, bytes > 0, Int(exactly: bytes) != nil else {
                throw .platform(.EINVAL)
            }
            let slot = Memory.Address.Count(stride)
            let heap = Memory.Heap(byteCount: Memory.Address.Count(bytes), alignment: page)

            let pool: Memory.Allocator<Memory.Heap>.Pool
            do throws(Memory.Pool.Error) {
                pool = try .init(carving: heap, slotSize: slot, slotAlignment: page)
            } catch {
                throw .platform(.EINVAL)
            }

            try driver._register(unsafe Memory.Address(pool.pointer(at: .zero)), slot, pool.capacity)
            return Buffer.Registered(pool: pool, size: slot, end: driver._unregister)
        }
    }
#endif
