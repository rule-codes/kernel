extension POSIX.Kernel.Thread {

    @safe
    public final class Local<Payload: AnyObject>: Sendable {
        #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
            @usableFromInline
            let _slot: ISO.`9945`.Kernel.Thread.Key
        #elseif os(Windows)
            @usableFromInline
            let _slot: Microsoft.Windows.`32`.Kernel.Thread.Index
        #endif

        @inlinable
        public init() throws(POSIX.Kernel.Thread.Error) {
            #if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
                _slot = try unsafe ISO.`9945`.Kernel.Thread.Key(destructor: _kernelThreadLocalRelease)
            #elseif os(Windows)
                _slot = try Microsoft.Windows.`32`.Kernel.Thread.Index()
            #endif
        }
    }
}

extension POSIX.Kernel.Thread.Local {

    @inlinable
    public var value: Payload? {
        get {
            guard let opaque = unsafe _slot.value else { return nil }
            return unsafe Unmanaged<Payload>.fromOpaque(opaque).takeUnretainedValue()
        }
        set {
            if let oldOpaque = unsafe _slot.value {
                unsafe Unmanaged<Payload>.fromOpaque(oldOpaque).release()
            }
            if let newValue {
                let retained = unsafe Unmanaged.passRetained(newValue).toOpaque()
                unsafe _slot.value = retained
            } else {
                unsafe _slot.value = nil
            }
        }
    }
}

#if canImport(Darwin) || canImport(Glibc) || canImport(Musl)
    @usableFromInline
    internal func _kernelThreadLocalRelease(_ raw: UnsafeMutableRawPointer) {
        unsafe Unmanaged<AnyObject>.fromOpaque(raw).release()
    }
#endif
