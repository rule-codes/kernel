public import Kernel

extension Memory.Lock.Token {

    public static func acquire(
        descriptor: borrowing Kernel.Descriptor,
        range: Kernel.Lock.Range,
        kind: Memory.Lock.Kind
    ) throws(Kernel.Lock.Error) -> Memory.Lock.Token {

        let duped: Kernel.Descriptor
        do throws(Kernel.Descriptor.Duplicate.Error) {
            duped = try Kernel.Descriptor.Duplicate.duplicate(descriptor)
        } catch {
            throw .unavailable
        }

        let kernelKind: Kernel.Lock.Kind
        switch kind {
        case .shared: kernelKind = .shared
        case .exclusive: kernelKind = .exclusive
        }

        try Kernel.Lock.lock(duped, range: range, kind: kernelKind)

        var ownedFd: Kernel.Descriptor? = consume duped
        return Memory.Lock.Token(release: {
            if let fd = ownedFd.take() { unlock(consume fd, range: range) }
        })
    }

    static func unlock(_ descriptor: consuming Kernel.Descriptor, range: Kernel.Lock.Range) {
        do throws(Kernel.Lock.Error) {
            try Kernel.Lock.unlock(descriptor, range: range)
        } catch {}
    }
}
