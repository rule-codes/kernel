import Cardinal
import Difference
import Testing

@testable import Kernel_Memory_Allocation

extension Memory.Test.Unit {
    @Test func `allocation delta preserves observation semantics`() {
        let baseline = Memory.Allocation.Statistics(
            allocations: 3,
            deallocations: 1,
            bytesAllocated: 16,
            availability: .available,
            scope: .thread,
            instrumentation: .interposed
        )
        let current = Memory.Allocation.Statistics(
            allocations: 8,
            deallocations: 4,
            bytesAllocated: 80,
            availability: .available,
            scope: .thread,
            instrumentation: .interposed
        )

        let delta = Memory.Allocation.Statistics.delta(from: baseline, to: current)
        #expect(delta.allocations == 5)
        #expect(delta.deallocations == 3)
        #expect(delta.bytes == 64)
        #expect(delta.availability == .available)
        #expect(delta.scope == .thread)
        #expect(delta.instrumentation == .interposed)
    }
}

extension Memory.Test.Performance {
    @Test func `platform allocation observation is real and labelled`() {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
            let snapshot = Memory.Allocation.Statistics.capture()
            let storage = Array(repeating: UInt8(1), count: 1_048_576)
            let statistics = Memory.Allocation.Statistics.delta(from: snapshot, to: Memory.Allocation.Statistics.capture())
            #expect(storage.count == 1_048_576)
            #expect(snapshot.availability == .available)
            #expect(snapshot.bytes.allocated > 0)
            #expect(statistics.availability == .available)

            #if os(Linux)
                #expect(statistics.scope == .thread)
                #expect(statistics.instrumentation == .interposed)
            #else
                #expect(statistics.scope == .process)
                #expect(statistics.instrumentation == .snapshot)
            #endif
        #else
            #expect(Memory.Allocation.Statistics.capture().availability == .unavailable)
        #endif
    }
}

extension Memory.Test.`Edge Case` {
    @Test func `a delta of two unlike observations says what they do not share`() {
        let first = Memory.Allocation.Statistics(
            allocations: 8,
            availability: .available,
            scope: .thread,
            instrumentation: .interposed
        )
        let second = Memory.Allocation.Statistics(allocations: 3, scope: .process, instrumentation: .snapshot)
        for (from, to, change) in [
            (first, second, Difference.negative(Difference.Magnitude(Cardinal(5)))),
            (second, first, Difference.positive(Difference.Magnitude(Cardinal(5)))),
        ] {
            let delta = Memory.Allocation.Statistics.delta(from: from, to: to)
            #expect(delta.allocations == change)
            #expect(delta.availability == .unavailable)
            #expect(delta.scope == .none)
            #expect(delta.instrumentation == .none)
        }
        let none = Memory.Allocation.Statistics()
        #expect(Memory.Allocation.Statistics.delta(from: none, to: none).availability == .unavailable)
    }
}
