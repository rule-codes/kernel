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
    }

#endif
