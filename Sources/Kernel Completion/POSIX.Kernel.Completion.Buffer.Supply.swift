#if !os(Windows)
    public import Memory
    public import Tagged

    extension POSIX.Kernel.Completion.Buffer {

        public struct Supply: ~Copyable {

            public let group: POSIX.Kernel.Completion.Buffer.Group

            package let ring: Ring

            package init(group: POSIX.Kernel.Completion.Buffer.Group, ring: Ring) {
                self.group = group
                self.ring = ring
            }

            deinit {
                ring.end()
            }
        }
    }

    extension POSIX.Kernel.Completion.Buffer.Supply {

        public var size: Memory.Address.Count { Memory.Address.Count(UInt(ring.length)) }

        public var count: Memory.Pool.Count { ring.count }

        public borrowing func take(
            _ event: POSIX.Kernel.Completion.Event
        ) throws(POSIX.Kernel.Completion.Error) -> POSIX.Kernel.Completion.Buffer.Provided? {
            if event.result == ring.exhausted {
                throw .exhausted
            }
            guard let index = event.buffer, let received = event.result.value else {
                return nil
            }
            guard
                Int(index.underlying) < Int(bitPattern: ring.count),
                UInt32(bitPattern: received) <= ring.length
            else {
                throw .invalidSlot
            }
            return POSIX.Kernel.Completion.Buffer.Provided(
                ring: ring,
                index: index,
                length: UInt32(bitPattern: received)
            )
        }
    }

    extension POSIX.Kernel.Completion {

        public func provide(
            group: Buffer.Group,
            count: Memory.Pool.Count,
            size: Memory.Address.Count
        ) throws(Error) -> Buffer.Supply {
            try Buffer.Supply(group: group, ring: driver._provide(group, count, size))
        }
    }
#endif

#if (!os(Windows))
    extension POSIX.Kernel.Completion.Buffer.Supply: Swift.Sendable {}
#endif
