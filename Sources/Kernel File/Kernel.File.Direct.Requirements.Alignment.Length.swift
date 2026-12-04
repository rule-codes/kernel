public import Memory

extension Kernel.File.Direct.Requirements.Alignment {

    public struct Length: Sendable {
        let alignment: Kernel.File.Direct.Requirements.Alignment
    }

    public var length: Length { Length(alignment: self) }
}

extension Kernel.File.Direct.Requirements.Alignment.Length {

    /// The alignment the length must meet.
    public var required: Memory.Alignment { alignment.required.length }

    public func isValid(_ length: Kernel.File.Size) -> Bool {
        let mask: Int64 = required.mask()
        return length.underlying & mask == 0
    }
}
