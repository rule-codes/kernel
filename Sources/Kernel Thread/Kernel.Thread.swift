#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)

    public import Darwin_Kernel
    public import POSIX_Kernel_Thread

    extension Kernel.Thread {

        public typealias QoS = Darwin.Kernel.Thread.QoS

        public static func set(qos: QoS) {
            Darwin.Kernel.Thread.current { thread in thread.set(qos: qos) }
        }
    }

#endif
