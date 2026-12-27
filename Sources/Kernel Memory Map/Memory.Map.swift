public import Kernel
@_spi(MemoryInternal) public import Memory

#if !os(Windows)
    extension Memory.Map {

        public init(
            fileDescriptor: borrowing Kernel.Descriptor,
            range: Range,
            access: Access = .read,
            sharing: Sharing = .shared,
            safety: Safety? = nil
        ) throws(Memory.Error) {
            try access.validate()

            let effectiveSafety = safety ?? (access.allows.write ? .default.write : .default.read)

            let userLen: Kernel.File.Size
            switch range {
            case .bytes(_, let length):
                userLen = length

            case .whole:
                let fileStats: Kernel.File.Stats
                do throws(Kernel.File.Stats.Error) {
                    fileStats = try Kernel.File.Stats.get(descriptor: fileDescriptor)
                } catch {
                    throw .stat(error)
                }
                userLen = fileStats.size
                guard userLen.isPositive else {
                    throw .size
                }
            }

            let requestedOffset = range.offset
            let alignedOffset = Self.allocationAligned(requestedOffset)
            let delta = Kernel.File.Size(requestedOffset - alignedOffset)
            let totalLength = userLen + delta
            let mappingLen = try totalLength.alignedUp(to: Memory.Map.Page.alignment)

            let mappingLenCount = Memory.Address.Count(UInt(mappingLen.underlying))

            let baseAddress: Memory.Address
            do throws(Self.Error) {
                baseAddress = try Self.map(
                    length: mappingLenCount,
                    protection: access.kernelProtection,
                    descriptor: fileDescriptor,
                    offset: alignedOffset,
                    flags: sharing.kernelOptions
                )
            } catch {
                throw Memory.Error(from: error)
            }

            let region = Self.Region(base: baseAddress, length: mappingLenCount)

            let lockToken: Memory.Lock.Token?
            if case .coordinated(let kind, let scope) = effectiveSafety {
                let lockRange = Self.computeLockRange(
                    scope: scope,
                    alignedOffset: alignedOffset,
                    mappingLength: mappingLen
                )
                do throws(Kernel.Lock.Error) {
                    lockToken = try Memory.Lock.Token.acquire(
                        descriptor: fileDescriptor,
                        range: lockRange,
                        kind: kind
                    )
                } catch {
                    do throws(Self.Error) {
                        try Self.unmap(region)
                    } catch {}
                    throw .fileLock(error)
                }
            } else {
                lockToken = nil
            }

            self.init(
                region: region,
                offset: Memory.Address.Count(UInt(delta.underlying)),
                length: Memory.Address.Count(UInt(userLen.underlying)),
                access: access,
                sharing: sharing,
                safety: effectiveSafety,
                lockToken: lockToken,
                unmap: { region in
                    do throws(Self.Error) {
                        try Self.unmap(region)
                    } catch {}
                }
            )
        }

        public static func open(
            fileDescriptor: borrowing Kernel.Descriptor,
            range: Range,
            access: Access = .read,
            sharing: Sharing = .shared,
            safety: Safety? = nil
        ) throws(Memory.Error) -> Self {
            try Self(
                fileDescriptor: fileDescriptor,
                range: range,
                access: access,
                sharing: sharing,
                safety: safety
            )
        }
    }
#endif

extension Memory.Map {

    static func computeLockRange(
        scope: Safety.Scope,
        alignedOffset: Kernel.File.Offset,
        mappingLength: Kernel.File.Size
    ) -> Kernel.Lock.Range {
        switch scope {
        case .file:
            return .file

        case .mapped:
            return Kernel.Lock.Range(
                forMappingAt: alignedOffset,
                length: mappingLength,
                granularity: Memory.Allocation.system
            )
        }
    }
}

#if os(Windows)
    extension Memory.Map {
        public static func open(
            fileHandle: borrowing Kernel.Descriptor,
            range: Range,
            access: Access = .read,
            sharing: Sharing = .shared,
            safety: Safety? = nil
        ) throws(Memory.Error) -> Self {
            try access.validate()

            let effectiveSafety = safety ?? (access.allows.write ? .default.write : .default.read)

            let userLen: Kernel.File.Size
            switch range {
            case .bytes(_, let length):
                userLen = length

            case .whole:
                let fileStats: Kernel.File.Stats
                do throws(Kernel.File.Stats.Error) {
                    fileStats = try Kernel.File.Stats.get(descriptor: fileHandle)
                } catch {
                    throw .stat(error)
                }
                userLen = fileStats.size
                guard userLen.isPositive else {
                    throw .size
                }
            }

            let requestedOffset = range.offset
            let alignedOffset = Self.allocationAligned(requestedOffset)
            guard let delta = Kernel.File.Size(requestedOffset - alignedOffset) else {
                throw .size
            }
            let totalLength = userLen + delta
            guard let mappingLen = try totalLength.alignedUp(to: Memory.Map.Page.alignment) else {
                throw .size
            }

            let mappingLenCount = Memory.Address.Count(UInt(mappingLen.underlying))

            let baseAddress: Memory.Address
            do throws(Self.Error) {
                baseAddress = try Self.map(
                    fd: fileHandle,
                    length: mappingLenCount,
                    protection: access.kernelProtection,
                    offset: alignedOffset,
                    flags: sharing.kernelOptions
                )
            } catch {
                throw Memory.Error(from: error)
            }

            let region = Self.Region(base: baseAddress, length: mappingLenCount)

            let lockToken: Memory.Lock.Token?
            if case .coordinated(let kind, let scope) = effectiveSafety {
                let lockRange = Self.computeLockRange(
                    scope: scope,
                    alignedOffset: alignedOffset,
                    mappingLength: mappingLen
                )
                do throws(Kernel.Lock.Error) {
                    lockToken = try Memory.Lock.Token.acquire(
                        descriptor: fileHandle,
                        range: lockRange,
                        kind: kind
                    )
                } catch {
                    do throws(Self.Error) {
                        try Self.unmap(addr: region.base, length: region.length)
                    } catch {}
                    throw .fileLock(error)
                }
            } else {
                lockToken = nil
            }

            return Self(
                region: region,
                offset: Memory.Address.Count(UInt(delta.underlying)),
                length: Memory.Address.Count(UInt(userLen.underlying)),
                access: access,
                sharing: sharing,
                safety: effectiveSafety,
                lockToken: lockToken,
                unmap: { region in

                    do throws(Self.Error) {
                        try Self.unmap(addr: region.base, length: region.length)
                    } catch {}
                }
            )
        }
    }
#endif

#if !os(Windows)
    extension Memory.Map {

        public init(
            anonymousLength length: Kernel.File.Size,
            access: Access = [.read, .write],
            sharing: Sharing = .private
        ) throws(Memory.Error) {
            try access.validate()

            let mappingLen = try length.alignedUp(to: Memory.Map.Page.alignment)
            let mappingLenCount = Memory.Address.Count(UInt(mappingLen.underlying))

            let region: Memory.Map.Region
            do throws(Self.Error) {
                region = try Self.Anonymous.map(length: mappingLenCount, protection: access.kernelProtection, sharing: sharing == .shared ? .shared : .private)
            } catch {
                throw Memory.Error(from: error)
            }

            self.init(
                region: region,
                offset: .zero,
                length: Memory.Address.Count(UInt(length.underlying)),
                access: access,
                sharing: sharing,
                safety: .unchecked,
                lockToken: nil,
                unmap: { region in
                    do throws(Self.Error) {
                        try Self.unmap(region)
                    } catch {}
                }
            )
        }

        public static func anonymous(
            length: Kernel.File.Size,
            access: Access = [.read, .write],
            sharing: Sharing = .private
        ) throws(Memory.Error) -> Self {
            try Self(anonymousLength: length, access: access, sharing: sharing)
        }
    }
#endif

#if os(Windows)
    extension Memory.Map {
        public static func anonymous(
            length: Kernel.File.Size,
            access: Access = [.read, .write],
            sharing: Sharing = .private
        ) throws(Memory.Error) -> Self {
            try access.validate()

            let mappingLen = try length.alignedUp(to: Memory.Map.Page.alignment)
            let mappingLenCount = Memory.Address.Count(UInt(mappingLen.underlying))

            let region: Memory.Map.Region
            do throws(Self.Error) {
                region = try Self.Anonymous.map(
                    length: mappingLenCount,
                    protection: access.kernelProtection
                )
            } catch {
                throw Memory.Error(from: error)
            }

            return Self(
                region: region,
                offset: .zero,
                length: Memory.Address.Count(UInt(length.underlying)),
                access: access,
                sharing: sharing,
                safety: .unchecked,
                lockToken: nil,
                unmap: { region in

                    do throws(Self.Error) {
                        try Self.Anonymous.unmap(addr: region.base, length: region.length)
                    } catch {}
                }
            )
        }
    }
#endif

#if os(Linux)
    extension Memory.Map {

        public init(
            fileDescriptor: borrowing Kernel.Descriptor,
            mmapOffset: Kernel.File.Offset,
            length: Kernel.File.Size,
            access: Access = [.read, .write],
            sharing: Sharing = .shared
        ) throws(Memory.Error) {
            try access.validate()

            let mappingLen = try length.alignedUp(to: Memory.Map.Page.alignment)
            let mappingLenCount = Memory.Address.Count(UInt(mappingLen.underlying))

            let baseAddress: Memory.Address
            do throws(Self.Error) {
                baseAddress = try Self.map(
                    length: mappingLenCount,
                    protection: access.kernelProtection,
                    descriptor: fileDescriptor,
                    offset: mmapOffset,
                    flags: sharing.kernelOptions
                )
            } catch {
                throw Memory.Error(from: error)
            }

            let region = Self.Region(base: baseAddress, length: mappingLenCount)

            self.init(
                region: region,
                offset: .zero,
                length: Memory.Address.Count(UInt(length.underlying)),
                access: access,
                sharing: sharing,
                safety: .unchecked,
                lockToken: nil,
                unmap: { region in
                    do throws(Self.Error) {
                        try Self.unmap(region)
                    } catch {}
                }
            )
        }
    }
#endif

extension Memory.Map {

    public consuming func unmap() {
        guard let currentRegion = _region else { return }

        _lockToken?.release()

        _unmap(currentRegion)

        _region = nil
    }
}

#if !os(Windows)
    extension Memory.Map {

        public consuming func remap(
            fileDescriptor: borrowing Kernel.Descriptor,
            range: Range
        ) throws(Memory.Error) -> Self {
            let capturedAccess = access
            let capturedSharing = sharing
            let capturedSafety = safety

            self.unmap()

            return try Self(
                fileDescriptor: fileDescriptor,
                range: range,
                access: capturedAccess,
                sharing: capturedSharing,
                safety: capturedSafety
            )
        }
    }
#endif

#if os(Windows)
    extension Memory.Map {
        public consuming func remap(
            fileHandle: borrowing Kernel.Descriptor,
            range: Range
        ) throws(Memory.Error) -> Self {
            let capturedAccess = access
            let capturedSharing = sharing
            let capturedSafety = safety

            self.unmap()

            return try Self.open(
                fileHandle: fileHandle,
                range: range,
                access: capturedAccess,
                sharing: capturedSharing,
                safety: capturedSafety
            )
        }
    }
#endif

extension Memory.Map {

    public subscript(index: Index) -> Byte {
        get {
            precondition(index < endIndex, "Index out of bounds")
            guard let base = unsafe baseAddress else {
                preconditionFailure("Mapping is not valid")
            }
            return Byte(
                unsafe base.load(
                    fromByteOffset: Int(bitPattern: index.underlying),
                    as: UInt8.self
                )
            )
        }
        nonmutating set {
            precondition(access.allows.write, "Mapping does not allow writes")
            precondition(index < endIndex, "Index out of bounds")
            guard let base = unsafe _mutableBaseAddress else {
                preconditionFailure("Mapping is not valid")
            }
            unsafe base.storeBytes(
                of: newValue.underlying,
                toByteOffset: Int(bitPattern: index.underlying),
                as: UInt8.self
            )
        }
    }

    @unsafe
    public func withUnsafeBytes<T, E: Swift.Error>(
        _ body: (UnsafeRawBufferPointer) throws(E) -> T
    ) throws(E) -> T {
        guard let base = unsafe baseAddress else {
            preconditionFailure("Mapping is not valid")
        }
        let buffer = unsafe UnsafeRawBufferPointer(
            start: base,
            count: Int(bitPattern: _length.underlying)
        )
        return try unsafe body(buffer)
    }

    @unsafe
    public func withUnsafeMutableBytes<T, E: Swift.Error>(
        _ body: (UnsafeMutableRawBufferPointer) throws(E) -> T
    ) throws(E) -> T {
        precondition(access.allows.write, "Mapping does not allow writes")
        guard let base = unsafe _mutableBaseAddress else {
            preconditionFailure("Mapping is not valid")
        }
        let buffer = unsafe UnsafeMutableRawBufferPointer(
            start: base,
            count: Int(bitPattern: _length.underlying)
        )
        return try unsafe body(buffer)
    }
}

extension Memory.Map {

    public mutating func protect(_ newAccess: Access) throws(Memory.Error) {
        try newAccess.validate()

        guard let region = _region else {
            throw .unmapped
        }
        let base = region.base

        do throws(Self.Error) {
            try Self.protect(
                addr: base,
                length: region.length,
                protection: newAccess.kernelProtection
            )
            access = newAccess
        } catch {
            throw Memory.Error(from: error)
        }
    }
}

extension Memory.Map {

    public func sync(completion: Completion = .awaited) throws(Memory.Error) {
        guard let region = _region else {
            throw .unmapped
        }
        let base = region.base

        do throws(Self.Error) {
            #if os(Windows)
                try Self.sync(addr: base, length: region.length)
            #else
                let flags: Memory.Map.Sync.Options =
                    switch completion {
                    case .awaited: .sync
                    case .scheduled: .async
                    }
                try Self.sync(addr: base, length: region.length, flags: flags)
            #endif
        } catch {
            throw Memory.Error(from: error)
        }
    }

    public func advise(_ advice: Memory.Map.Advice) {
        guard let region = _region else { return }
        Self.advise(addr: region.base, length: region.length, advice: advice)
    }
}

extension Memory.Map {

    var mappingBaseAddress: Memory.Address? { _region?.base }

    private static func allocationAligned(_ offset: Kernel.File.Offset) -> Kernel.File.Offset {
        let mask: Int64 = Memory.Allocation.alignment.mask()
        return Kernel.File.Offset(offset.underlying & ~mask)
    }

    @unsafe
    public var baseAddress: UnsafeRawPointer? {
        guard let base = mappingBaseAddress else { return nil }
        // SAFETY: mmap returns a raw pointer (FFI); the offset is the distance from the aligned start to the
        // requested start, which lies inside the mapping.
        return unsafe UnsafeRawPointer(unchecked: base).advanced(by: Int(bitPattern: _offset.underlying))
    }

    @unsafe
    var _mutableBaseAddress: UnsafeMutableRawPointer? {
        guard access.allows.write, let base = mappingBaseAddress else { return nil }
        // SAFETY: mmap returns a raw pointer (FFI); the offset is the distance from the aligned start to the
        // requested start, which lies inside the mapping.
        return unsafe UnsafeMutableRawPointer(unchecked: base).advanced(by: Int(bitPattern: _offset.underlying))
    }

    public var endIndex: Index {
        Index(Ordinal(_length.underlying))
    }

    public var isMapped: Bool { _region != nil }
}

extension Memory.Map {

    public typealias Index = Tagged<Memory.Map, Ordinal>

    public typealias Offset = Index.Offset
}

extension Memory.Map {

    public var debugDescription: Swift.String {
        let status = isMapped ? "mapped" : "unmapped"
        return
            "Map(\(status), length: \(_length), access: \(access), sharing: \(sharing), safety: \(safety))"
    }
}
