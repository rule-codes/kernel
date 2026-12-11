import Path
public import String

extension Swift.String {

    @inlinable
    public init(_ path: borrowing Path) {
        #if os(Windows)
            self = unsafe Swift.String(decodingCString: path.view.pointer, as: UTF16.self)
        #else
            self = unsafe Swift.String(cString: path.view.pointer)
        #endif
    }
}
