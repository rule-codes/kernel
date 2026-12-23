public import Kernel

extension Kernel.Thread.Test {

    public static func name() -> Swift.String? {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            do throws(Apple.Darwin.Kernel.Thread.Name.Error) {
                return try Apple.Darwin.Kernel.Thread.current {
                    (thread: borrowing Apple.Darwin.Kernel.Thread.Current) throws(Apple.Darwin.Kernel.Thread.Name.Error) in
                    try thread.name().rawValue
                }
            } catch {
                return nil
            }
        #elseif os(Linux)
            do throws(Linux.Kernel.Thread.Name.Error) {
                return try Linux.Kernel.Thread.Name.current().description
            } catch {
                return nil
            }
        #elseif os(Windows)
            do throws(Windows.Kernel.Thread.Error) {
                return try Windows.Kernel.Thread.Description.get()
            } catch {
                return nil
            }
        #else
            return nil
        #endif
    }
}
