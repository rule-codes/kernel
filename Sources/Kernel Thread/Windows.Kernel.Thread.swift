#if os(Windows)

    public import Microsoft_Windows_32_Kernel_Thread
    public import Windows_Kernel_Thread

    extension Windows.Kernel.Thread {

        @inlinable
        public static func create(
            _ body: @escaping @Sendable () -> Void
        ) throws(Windows.Kernel.Thread.Error) -> Windows.Kernel.Thread.Handle {
            try Microsoft.Windows.`32`.Kernel.Thread.create(body)
        }

        @inlinable
        public static func yield() {
            Microsoft.Windows.`32`.Kernel.Thread.yield()
        }
    }

    extension Windows.Kernel.Thread {

        public typealias Affinity = Microsoft.Windows.`32`.Kernel.Thread.Affinity

        public typealias Count = Tagged<Windows.Kernel.Thread, Cardinal>
    }

#endif
