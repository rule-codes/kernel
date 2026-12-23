#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS)
    extension POSIX.Kernel.Thread.Spawn {

        struct Label: Sendable {

            let name: Darwin.Kernel.Thread.Name

            init(_ text: Swift.String) {
                let cut = Options.cut(text, to: Self.limit)
                do throws(Darwin.Kernel.Thread.Name.Error) {
                    name = try Darwin.Kernel.Thread.Name(cut)
                } catch {
                    preconditionFailure("a cut thread name is valid: \(error)")
                }
            }
        }
    }

    extension POSIX.Kernel.Thread.Spawn.Label {

        static var limit: Int { Darwin.Kernel.Thread.Name.limit }

        func apply() {
            let name = name
            do throws(Darwin.Kernel.Thread.Name.Error) {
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

            let name: Linux.Kernel.Thread.Name

            init(_ text: Swift.String) {
                let cut = Options.cut(text, to: Self.limit)
                do throws(Linux.Kernel.Thread.Name.Error) {
                    name = try Linux.Kernel.Thread.Name(cut)
                } catch {
                    preconditionFailure("a cut thread name is valid: \(error)")
                }
            }
        }
    }

    extension POSIX.Kernel.Thread.Spawn.Label {

        static var limit: Int { Linux.Kernel.Thread.Name.capacity }

        func apply() {
            do throws(Linux.Kernel.Thread.Name.Error) {
                try Linux.Kernel.Thread.Name.set(name)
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
