public import Memory

extension Kernel.File.Direct.Requirements.Alignment {

    public struct Offset: Sendable {
        let alignment: Kernel.File.Direct.Requirements.Alignment
    }

    public var offset: Offset { Offset(alignment: self) }
}

extension Kernel.File.Direct.Requirements.Alignment.Offset {

    /// The alignment the offset must meet.
    public var required: Memory.Alignment { alignment.required.offset }

    public func isAligned(_ offset: Kernel.File.Offset) -> Bool {
        let mask: Int64 = required.mask()
        return offset.underlying & mask == 0
    }
}
