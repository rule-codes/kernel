public import Kernel
import Memory

extension Memory.Map {
    public enum Page {}
}

extension Memory.Map.Page {

    @inlinable
    public static var alignment: Memory.Alignment {
        get throws(Memory.Error) {
            do throws(Memory.Alignment.Error) {
                return try Memory.Page.size.alignment
            } catch {
                throw .map(.invalid(.alignment))
            }
        }
    }
}
