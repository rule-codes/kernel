#if os(Linux) || os(Android) || os(OpenBSD)

    public import POSIX_Kernel

    @available(*, deprecated, renamed: "POSIX.Kernel")
    public typealias Kernel = POSIX.Kernel

#endif
