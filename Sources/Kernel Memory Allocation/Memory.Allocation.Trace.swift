public import Cardinal
internal import Path

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    internal import Apple_Darwin
    internal import Apple_Darwin_Memory
#elseif os(Linux)
    internal import Linux_Kernel_Memory_Standard
#endif

extension Memory.Allocation {

    public struct Trace: Sendable, Hashable {

        public let stacks: [Stack]

        public let lost: Cardinal

        public init(stacks: [Stack] = [], lost: Cardinal = .zero) {
            self.stacks = stacks
            self.lost = lost
        }
    }
}

extension Memory.Allocation.Trace {

    public static func record(
        depth: Cardinal = Cardinal(UInt(64)),
        capacity: Cardinal = Cardinal(UInt(65_536)),
        _ body: () -> Void
    ) throws(Error) -> Self {
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
            typealias Platform = Apple.Darwin.Memory.Allocation.Trace
        #elseif os(Linux)
            typealias Platform = Linux.Memory.Allocation.Trace
        #endif
        #if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux)
            guard let recorded = Platform.record(depth: depth, capacity: capacity, body) else { throw .exhausted }
            return Platform.unrecorded {
                var frames: [UInt: Frame] = [:]
                for (address, frame) in Platform.frames(recorded.calls.lazy.flatMap(\.addresses)) {
                    #if os(Linux)
                        let (file, line) = (frame.file, frame.line)
                    #else
                        let (file, line): (Path?, Cardinal?) = (nil, nil)
                    #endif
                    frames[address] = Frame(
                        module: frame.module,
                        symbol: frame.symbol,
                        offset: frame.offset,
                        file: file,
                        line: line
                    )
                }
                return Self(calls: recorded.calls.map { ($0.addresses, $0.bytes) }, frames: frames, lost: recorded.lost)
            }
        #else
            throw .unavailable
        #endif
    }

    private init(calls: [(addresses: [UInt], bytes: Cardinal)], frames: [UInt: Frame], lost: Cardinal) {
        var totals: [[UInt]: (calls: Cardinal, bytes: Cardinal)] = [:]
        for call in calls {
            let total = totals[call.addresses] ?? (.zero, .zero)
            totals[call.addresses] = (total.calls + .one, total.bytes + call.bytes)
        }
        let ordered = totals.sorted { first, second in
            if first.value.calls != second.value.calls { return first.value.calls > second.value.calls }
            if first.value.bytes != second.value.bytes { return first.value.bytes > second.value.bytes }
            return first.key.lexicographicallyPrecedes(second.key)
        }
        self.init(
            stacks: ordered.map { addresses, total in
                Stack(
                    frames: addresses.map { frames[$0] ?? Frame(module: "", symbol: nil, offset: Cardinal($0)) },
                    calls: total.calls,
                    bytes: total.bytes
                )
            },
            lost: lost
        )
    }
}

extension Memory.Allocation.Trace {

    public var folded: String {
        var lines: [(frames: String, calls: Cardinal)] = []
        var positions: [String: Int] = [:]
        for stack in stacks {
            let line = stack.frames.reversed()
                .map { $0.description.split(separator: ";").joined(separator: ":") }
                .joined(separator: ";")
            if let position = positions[line] {
                lines[position].calls += stack.calls
            } else {
                positions[line] = lines.count
                lines.append((line, stack.calls))
            }
        }
        return lines.map { "\($0.frames) \(UInt($0.calls))\n" }.joined()
    }
}
