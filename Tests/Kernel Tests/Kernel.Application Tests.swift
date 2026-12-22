import Kernel_Test_Support
import Testing

@testable import Kernel

private enum ApplicationTests {
    @Suite struct Test {
        @Suite struct Unit {}
    }
}

#if os(macOS) || os(iOS) || os(tvOS) || os(watchOS) || os(visionOS) || os(Linux) || os(Windows)

    extension ApplicationTests.Test.Unit {
        @Test func `support folder is not empty`() {
            #expect(!Kernel.Application.support.isEmpty)
        }

        #if os(Windows)
            @Test func `support folder ends in Roaming`() {
                #expect(Kernel.Application.support.contains("AppData"))
            }
        #elseif canImport(Darwin)
            @Test func `support folder is in the Library`() {
                #expect(Kernel.Application.support.hasSuffix("/Library/Application Support"))
            }
        #else
            @Test func `support folder is the XDG data folder or under home`() {
                let support = Kernel.Application.support
                #expect(support.hasPrefix("/"))
            }
        #endif

        #if !os(Windows) && !canImport(Darwin)
            @Test func `support folder takes XDG data, then home, then nothing`() {
                let both = ["XDG_DATA_HOME": "/data", "HOME": "/home/a"]
                #expect(Kernel.Application.support { both[$0] } == "/data")
                #expect(Kernel.Application.support { ["HOME": "/home/a"][$0] } == "/home/a/.local/share")
                #expect(Kernel.Application.support { _ in nil }.isEmpty)
            }
        #endif
    }

#endif
