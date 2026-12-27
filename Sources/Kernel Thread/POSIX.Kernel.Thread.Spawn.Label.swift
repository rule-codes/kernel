#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    extension POSIX.Kernel.Thread.Spawn {

        struct Label: Sendable {

            let text: Swift.String

            init(_ text: Swift.String) {
                self.text = Options.cut(text, to: Self.limit)
            }
        }
    }

    extension POSIX.Kernel.Thread.Spawn.Label {

        static var limit: Int { Darwin.Kernel.Thread.Name.limit }

        func apply() {
            do throws(Darwin.Kernel.Thread.Name.Error) {
                let name = try Darwin.Kernel.Thread.Name(text)
                try Darwin.Kernel.Thread.current {
                    (thread: borrowing Darwin.Kernel.Thread.Current) throws(Darwin.Kernel.Thread.Name.Error) in
                    try thread.set(name: name)
                }
            } catch {
            }
        }
    }
#elseif os(Linux) || os(Android)
    internal import Linux_Kernel

    extension POSIX.Kernel.Thread.Spawn {

        struct Label: Sendable {

            let text: Swift.String

            init(_ text: Swift.String) {
                self.text = Options.cut(text, to: Self.limit)
            }
        }
    }

    extension POSIX.Kernel.Thread.Spawn.Label {

        static var limit: Int { Linux.Kernel.Thread.Name.capacity }

        func apply() {
            do throws(Linux.Kernel.Thread.Name.Error) {
                try Linux.Kernel.Thread.Name.set(Linux.Kernel.Thread.Name(text))
            } catch {
            }
        }
    }
#elseif !os(Windows)
    extension POSIX.Kernel.Thread.Spawn {

        struct Label: Sendable {

            init(_ text: Swift.String) {}
        }
    }

    extension POSIX.Kernel.Thread.Spawn.Label {

        static var limit: Int { .max }

        func apply() {}
    }
#endif
