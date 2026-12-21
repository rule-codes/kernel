public import Kernel

extension Memory.Map.Page {

    public enum Align {}
}

extension Memory.Map.Page.Align {

    @inlinable
    public static func down(_ size: Kernel.File.Size) throws(Memory.Error) -> Kernel.File.Size {
        try size.alignedDown(to: Memory.Map.Page.alignment)
    }

    @inlinable
    public static func up(_ size: Kernel.File.Size) throws(Memory.Error) -> Kernel.File.Size {
        try size.alignedUp(to: Memory.Map.Page.alignment)
    }
}
