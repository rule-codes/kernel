public import Kernel
import Memory

extension Memory.Map {
    public enum Page {}
}

extension Memory.Map.Page {

    @inlinable
    public static var alignment: Memory.Alignment {
        get throws(Memory.Error) {
            Memory.Page.size.alignment
        }
    }
}
