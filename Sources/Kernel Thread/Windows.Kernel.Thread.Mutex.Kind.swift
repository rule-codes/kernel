#if os(Windows)

    public import Windows_Kernel_Thread

    extension Windows.Kernel.Thread.Mutex {

        public enum Kind {
            case `default`
        }
    }

#endif
