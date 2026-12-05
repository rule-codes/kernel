extension Time.Instant {

    @inlinable
    package init(seconds: Int64, nanoseconds: Int32) {
        self.init(
            _unchecked: (),
            secondsSinceUnixEpoch: seconds,
            nanosecondFraction: nanoseconds
        )
    }

    @inlinable
    package init(seconds: Int64) {
        self.init(seconds: seconds, nanoseconds: 0)
    }

    @inlinable
    var totalNanoseconds: Int64 {
        seconds * 1_000_000_000 + Int64(nanoseconds)
    }

    @inlinable
    package init(totalNanoseconds: Int64) {
        self.init(
            seconds: totalNanoseconds / 1_000_000_000,
            nanoseconds: Int32(totalNanoseconds % 1_000_000_000)
        )
    }
}
