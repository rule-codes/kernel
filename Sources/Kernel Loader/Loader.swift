#if Loader
    internal import Type_Metadata_Shims

    extension Loader {

        public static func types(
            named substring: some StringProtocol
        ) -> [Any.Type] {
            let needle = Array(substring.utf8.prefix { $0 != 0 })
            var result: [Any.Type] = []

            for bounds in Self.Section.all(.swift.types) {
                unsafe append(typesIn: bounds.buffer, nameContaining: needle, to: &result)
            }

            return result
        }

        static func append(
            typesIn records: UnsafeRawBufferPointer,
            nameContaining needle: [UInt8],
            to result: inout [Any.Type]
        ) {
            guard let baseAddress = records.baseAddress else { return }
            for index in 0..<(records.count / 4) {
                if let type = unsafe type(record: baseAddress + index * 4, nameContaining: needle) { result.append(type) }
            }
        }
    }

    extension Loader {

        private static func word(at address: UnsafeRawPointer) -> UInt32 {
            unsafe address.loadUnaligned(as: UInt32.self)
        }

        private static func relative(_ field: UnsafeRawPointer, mask: Int32 = 0) -> UnsafeRawPointer? {
            let offset = unsafe Int32(bitPattern: word(at: field)) & ~mask
            guard offset != 0 else { return nil }
            return unsafe field + Int(offset)
        }

        static func descriptor(record: UnsafeRawPointer) -> UnsafeRawPointer? {
            guard let target = unsafe relative(record, mask: 3) else { return nil }
            switch unsafe word(at: record) & 3 {
            case 0: return unsafe target
            case 1: return unsafe swt_loadTypeDescriptor(indirectSlot: target)
            default: return nil
            }
        }

        private static func type(record: UnsafeRawPointer, nameContaining needle: [UInt8]) -> Any.Type? {
            guard let descriptor = unsafe descriptor(record: record) else { return nil }

            let flags = unsafe word(at: descriptor)
            guard flags & 0x80 == 0 else { return nil }

            guard let name = unsafe relative(descriptor + 8),
                unsafe contains(cString: name, needle)
            else { return nil }

            let field = unsafe descriptor + 12
            #if arch(wasm32)
                let raw = UInt(unsafe word(at: field))
                let access = unsafe UnsafeRawPointer(bitPattern: raw)
            #else
                let access = unsafe relative(field)
            #endif

            guard let access = unsafe access, let metadata = unsafe swt_callMetadataAccess(function: access) else { return nil }
            return unsafe unsafeBitCast(metadata, to: Any.Type.self)
        }

        private static func contains(cString string: UnsafeRawPointer, _ needle: [UInt8]) -> Bool {
            let bytes = unsafe string.assumingMemoryBound(to: UInt8.self)
            var start = 0
            while true {
                var matched = 0
                while matched < needle.count, unsafe bytes[start + matched] == needle[matched] {
                    matched += 1
                }
                if matched == needle.count { return true }
                if unsafe bytes[start] == 0 { return false }
                start += 1
            }
        }
    }
#endif
