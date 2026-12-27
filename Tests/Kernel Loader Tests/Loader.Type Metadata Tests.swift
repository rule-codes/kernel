#if Loader
    @testable import Kernel_Loader
    import Testing

    enum `Loader Tests` {}

    extension `Loader Tests` {
        @Suite struct Test {

            fileprivate struct MetadataDiscoveryProbe {}

            @Suite struct Unit {
                @Test func `a type declared in this module is discoverable by name`() {
                    let found = Loader.types(named: "MetadataDiscoveryProbe")

                    #if canImport(Darwin) || os(Linux)
                        #expect(
                            found.contains { $0 == `Loader Tests`.Test.MetadataDiscoveryProbe.self },
                            "The probe type must be recoverable from the type metadata section"
                        )
                    #else
                        #expect(found.isEmpty)
                    #endif
                }

                @Test func `a name matched by no type yields no results`() {
                    #expect(Loader.types(named: "NoTypeAnywhereCarriesThisName_9F3A1C").isEmpty)
                }

                @Test func `discovery is repeatable`() {
                    let first = Loader.types(named: "MetadataDiscoveryProbe").count
                    let second = Loader.types(named: "MetadataDiscoveryProbe").count
                    #expect(first == second)
                }
            }
        }
    }

    extension `Loader Tests`.Test.Unit {

        static func found(_ words: [Int: Int32], named name: String = "Probe") -> Int {
            var memory = [Int32](repeating: 0, count: 16)
            for (index, word) in words { memory[index] = word }
            return memory.withUnsafeMutableBytes { bytes in
                unsafe bytes[32..<37].copyBytes(from: Array("Probe".utf8))
                var types: [Any.Type] = []
                unsafe Loader.append(
                    typesIn: UnsafeRawBufferPointer(rebasing: bytes[..<4]),
                    nameContaining: Array(name.utf8),
                    to: &types
                )
                return types.count
            }
        }

        @Test func `a record that names no usable type is passed over`() {
            #expect(Self.found([:]) == 0)
            #expect(Self.found([0: 16 | 2, 6: 8]) == 0)
            #expect(Self.found([0: 48 | 1]) == 0)
            #expect(Self.found([0: 16, 4: 0x80, 6: 8]) == 0)
            #expect(Self.found([0: 16]) == 0)
            #expect(Self.found([0: 16, 6: 8], named: "Other") == 0)
            #expect(Self.found([0: 16, 6: 8]) == 0)
        }

        @Test func `a record names its descriptor itself or by a slot that holds the address`() {
            var words: [UInt] = [0, 0]
            words.withUnsafeMutableBytes { bytes in
                let descriptor = UnsafeRawPointer(bytes.baseAddress!)
                unsafe bytes.storeBytes(of: UInt(bitPattern: descriptor), toByteOffset: 8, as: UInt.self)
                unsafe bytes.storeBytes(of: 8 | 1, as: Int32.self)
                #expect(unsafe Loader.descriptor(record: descriptor) == descriptor)
                unsafe bytes.storeBytes(of: 4, as: Int32.self)
                #expect(unsafe Loader.descriptor(record: descriptor) == descriptor + 4)
            }
        }

        @Test func `a part of a name finds its type`() {
            #if canImport(Darwin) || os(Linux)
                #expect(Loader.types(named: "DiscoveryProbe").contains { $0 == `Loader Tests`.Test.MetadataDiscoveryProbe.self })
            #endif
        }

        @Test func `a section without memory holds no types`() {
            var types: [Any.Type] = []
            unsafe Loader.append(typesIn: UnsafeRawBufferPointer(start: nil, count: 0), nameContaining: [], to: &types)
            #expect(types.isEmpty)
        }
    }
#endif
