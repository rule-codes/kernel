#if !os(Windows)

    import Kernel
    import Testing

    @testable import Kernel_File

    @Suite struct `POSIX.Kernel.File.Open.Configuration Tests` {

        @Test func `a configuration asks the system for what it says and no more`() {
            var configuration = Kernel.File.Open.Configuration(mode: .write)
            #expect(configuration.options(for: .buffered) == [])
            configuration.create = true
            #expect(configuration.options(for: .buffered) == .create)
            configuration.truncate = true
            #expect(configuration.options(for: .buffered) == [.create, .truncate])
            #if os(Linux)
                #expect(configuration.options(for: .direct) == [.create, .truncate, .direct])
            #else
                #expect(configuration.options(for: .direct) == [.create, .truncate, .noCache])
            #endif
        }
    }

#endif
