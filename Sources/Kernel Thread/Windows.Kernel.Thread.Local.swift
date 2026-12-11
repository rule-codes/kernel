#if os(Windows)
    public import Microsoft_Windows_32_Kernel_Thread
    public import Windows_Kernel_Thread

    extension Windows.Kernel.Thread {

        @safe
        public final class Local<Payload: AnyObject>: Sendable {
            @usableFromInline
            let _slot: Microsoft.Windows.`32`.Kernel.Thread.Index

            @inlinable
            public init() throws(Windows.Kernel.Thread.Error) {
                _slot = try Microsoft.Windows.`32`.Kernel.Thread.Index()
            }
        }
    }

    extension Windows.Kernel.Thread.Local {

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
#endif
