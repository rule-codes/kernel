public import Kernel
import Memory
public import Memory_Allocation

extension Memory.Allocation {

    @inlinable
    public static var granularity: Memory.Allocation.Granularity {
        Self.system
    }

    @inlinable
    public static var alignment: Memory.Alignment {
        granularity.underlying
    }

    public static var align: Align.Type { Align.self }
}
