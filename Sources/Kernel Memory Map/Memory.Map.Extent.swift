public import Kernel

extension Memory.Map {

    struct Extent {

        let offset: Memory.Address.Count

        let length: Memory.Address.Count

        let region: Memory.Address.Count

        let pages: Kernel.File.Size
    }
}

extension Memory.Map {

    static func extent(length: Kernel.File.Size, after offset: Int64 = 0) throws(Memory.Error) -> Extent {
        let end = offset.addingReportingOverflow(length.underlying)
        guard length.underlying > 0, !end.overflow else { throw .map(.invalid(.length)) }
        let pages = try Page.alignment.align(upReportingOverflow: end.partialValue)
        guard !pages.overflow,
            let start = UInt(exactly: offset),
            let count = UInt(exactly: length.underlying),
            let region = UInt(exactly: pages.partialValue)
        else { throw .map(.invalid(.length)) }
        return Extent(
            offset: Memory.Address.Count(start),
            length: Memory.Address.Count(count),
            region: Memory.Address.Count(region),
            pages: Kernel.File.Size(pages.partialValue)
        )
    }
}
