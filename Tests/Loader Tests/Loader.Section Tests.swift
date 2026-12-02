#if Loader
    import Loader
    import Loader_Test_Support
    import Testing

    enum `Loader.Section Tests` {}

    extension `Loader.Section Tests` {
        @Suite struct Tests {
            @Suite struct Unit {
                @Test func `type metadata sections are discoverable in the loaded image`() {
                    let bounds = Array(Loader.Section.all(.swiftTypeMetadata))

                    #if canImport(Darwin) || os(Linux)
                        #expect(
                            bounds.isEmpty == false,
                            "A Swift test binary always carries a type metadata section"
                        )
                    #else
                        #expect(bounds.isEmpty)
                    #endif
                }

                @Test func `every discovered section bound spans a non-empty buffer`() {
                    for bound in Loader.Section.all(.swiftTypeMetadata) {
                        let buffer = unsafe bound.buffer
                        #expect(buffer.count > 0)
                        #expect(unsafe buffer.baseAddress != nil)
                    }
                }

                @Test func `test content sections enumerate without fault`() {
                    var count = 0
                    for bound in Loader.Section.all(.swiftTestContent) {
                        #expect(unsafe bound.buffer.count >= 0)
                        count += 1
                    }
                    #expect(count >= 0)
                }

                @Test func `enumeration is repeatable`() {
                    let first = Array(Loader.Section.all(.swiftTypeMetadata)).count
                    let second = Array(Loader.Section.all(.swiftTypeMetadata)).count
                    #expect(first == second)
                }
            }
        }
    }
#endif
