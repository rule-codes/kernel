extension Swift.Duration {

    func saturated(adding other: Self) -> Self {
        let sum = attoseconds.addingReportingOverflow(other.attoseconds)
        guard sum.overflow else { return Self(attoseconds: sum.partialValue) }
        return Self(attoseconds: other.attoseconds < 0 ? .min : .max)
    }
}
