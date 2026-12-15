#if os(Windows)

    public import Windows

    public typealias Kernel = Windows.Kernel

#else

    public import POSIX

    public typealias Kernel = POSIX.Kernel

#endif
