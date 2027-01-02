public import Memory_Allocation

#if os(Linux)
    internal import Linux_Kernel
#endif

extension Memory.Allocation {

    public static func collect() {
        #if os(Linux)
            Linux.Kernel.Memory.Allocation.collect()
        #endif
    }
}
