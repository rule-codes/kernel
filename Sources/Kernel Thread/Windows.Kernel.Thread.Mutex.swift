#if os(Windows)

    public import Windows_Kernel_Thread

    extension Windows.Kernel.Thread.Mutex {

        public convenience init(kind: Kind) {
            switch kind {
            case .default:
                self.init()
            }
        }
    }

#endif
