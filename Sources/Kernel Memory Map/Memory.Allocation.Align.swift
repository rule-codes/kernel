public import Kernel
import Memory
public import Memory_Allocation

extension Memory.Allocation {

    public enum Align {}
}

extension Memory.Allocation.Align {

    @inlinable
    public static func down(_ offset: Kernel.File.Offset) -> Kernel.File.Offset {
        let magnitude: Int64 = Memory.Allocation.alignment.magnitude()
        let aligned = offset.underlying & ~(magnitude - 1)
        return Kernel.File.Offset(aligned)
    }

    @inlinable
    public static func up(_ offset: Kernel.File.Offset) -> Kernel.File.Offset {
        let magnitude: Int64 = Memory.Allocation.alignment.magnitude()
        let aligned = (offset.underlying + magnitude - 1) & ~(magnitude - 1)
        return Kernel.File.Offset(aligned)
    }

    @inlinable
    public static func down(_ size: Kernel.File.Size) -> Kernel.File.Size {
        size.alignedDown(to: Memory.Allocation.alignment)
    }

    @inlinable
    public static func up(_ size: Kernel.File.Size) -> Kernel.File.Size {
        size.alignedUp(to: Memory.Allocation.alignment)
    }
}
