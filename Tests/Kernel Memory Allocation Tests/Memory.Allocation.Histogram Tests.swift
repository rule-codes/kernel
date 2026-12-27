import Testing

@testable import Kernel_Memory_Allocation

extension Memory.Test.`Edge Case` {
    @Test func `histogram of a single value has one bucket holding it`() {
        let histogram = Memory.Allocation.Histogram(values: [42], buckets: 10 as Cardinal)
        #expect(histogram.buckets.count == 1)
        #expect(histogram.buckets.first?.range == 42...42)
        #expect(histogram.buckets.first?.count == 1)
    }

    @Test func `histogram whose values span fewer integers than buckets clamps the bucket count`() {
        let histogram = Memory.Allocation.Histogram(values: [1, 2, 2, 3], buckets: 10 as Cardinal)
        #expect(histogram.buckets.count == 3)
        #expect(histogram.buckets.map(\.count) == [1, 2, 1])
        #expect(histogram.buckets.allSatisfy { $0.range.count == 1 })
    }

    @Test func `histogram over a wide span keeps the requested bucket count and every value`() {
        let values = Array(0..<100)
        let histogram = Memory.Allocation.Histogram(values: values, buckets: 10 as Cardinal)
        #expect(histogram.buckets.count == 10)
        #expect(histogram.buckets.reduce(0) { $0 + $1.count } == values.count)
    }

    @Test func `histogram of unsorted values puts the remainder in the last bucket`() {
        let histogram = Memory.Allocation.Histogram(values: [10, 0, 7, 3, 9, 2, 5], buckets: 3 as Cardinal)
        #expect(histogram.buckets.map(\.range) == [0...2, 3...5, 6...10])
        #expect(histogram.buckets.map(\.count) == [2, 2, 3])
    }

    @Test func `histogram of the smallest and the largest integer covers every integer`() {
        let values = [Int.min, -1, 0, Int.max]
        let two = Memory.Allocation.Histogram(values: values, buckets: 2 as Cardinal)
        #expect(two.buckets.map(\.range) == [Int.min...(-1), 0...Int.max])
        #expect(two.buckets.map(\.count) == [2, 2])
        let one = Memory.Allocation.Histogram(values: values, buckets: 1 as Cardinal)
        #expect(one.buckets.map(\.range) == [Int.min...Int.max])
        #expect(one.buckets.map(\.count) == [4])
    }

    @Test func `histogram of no values or no buckets is empty`() {
        #expect(Memory.Allocation.Histogram(values: [], buckets: 3 as Cardinal).buckets.isEmpty)
        #expect(Memory.Allocation.Histogram(values: [1], buckets: .zero).buckets.isEmpty)
    }
}
