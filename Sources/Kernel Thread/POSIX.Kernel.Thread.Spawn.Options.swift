#if !os(Windows)
    extension POSIX.Kernel.Thread.Spawn {

        public struct Options: Sendable, Equatable, Hashable {

            public var name: Swift.String?

            public var stack: Stack?

            public var priority: Priority?

            public init(
                name: Swift.String? = nil,
                stack: Stack? = nil,
                priority: Priority? = nil
            ) {
                self.name = name
                self.stack = stack
                self.priority = priority
            }
        }
    }

    extension POSIX.Kernel.Thread.Spawn.Options {

        public typealias Stack = POSIX.Kernel.Thread.Attributes.Stack

        public typealias Priority = POSIX.Kernel.Thread.Scheduling
    }

    extension POSIX.Kernel.Thread.Spawn.Options {

        @usableFromInline
        var attributes: POSIX.Kernel.Thread.Attributes {
            POSIX.Kernel.Thread.Attributes(stack: stack, scheduling: priority)
        }
    }

    extension POSIX.Kernel.Thread.Spawn.Options {

        @usableFromInline
        static func cut(_ name: Swift.String, to limit: Int) -> Swift.String {
            var result = ""
            var length = 0
            for character in name {
                if character.utf8.contains(0) { break }
                let size = character.utf8.count
                guard length + size <= limit else { break }
                result.append(character)
                length += size
            }
            return result
        }
    }
#endif
