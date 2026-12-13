#if os(Windows)
    public import Windows

    extension Windows.Kernel {

        public enum Wakeup {}
    }
#endif
