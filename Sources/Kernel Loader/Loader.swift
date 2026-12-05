#if Loader
    internal import Type_Metadata_Shims

    extension Loader {

        /// The non-generic types of every loaded image whose name contains `substring`.
        public static func types(
            named substring: some StringProtocol
        ) -> [Any.Type] {
            let needle = Array(substring.utf8.prefix { $0 != 0 })
            var result: [Any.Type] = []

            for bounds in Self.Section.all(.swift.types) {
                let buffer = unsafe bounds.buffer
                guard let baseAddress = buffer.baseAddress else { continue }
                let stride = MemoryLayout<Int32>.size

                for offset in Swift.stride(from: 0, to: buffer.count - stride + 1, by: stride) {
                    if let metatype = unsafe Self.type(record: baseAddress + offset, nameContaining: needle) {
                        result.append(metatype)
                    }
                }
            }

            return result
        }
    }

    // The Swift ABI's records of the types an image declares, read as the runtime lays them out.
    extension Loader {

        /// A relative pointer: a 32-bit offset from its own address, whose low bits under `mask` hold flags. Zero is null.
        private static func relative(_ field: UnsafeRawPointer, mask: Int32 = 0) -> UnsafeRawPointer? {
            let offset = unsafe field.loadUnaligned(as: Int32.self) & ~mask
            guard offset != 0 else { return nil }
            return unsafe field + Int(offset)
        }

        /// A type metadata record is a relative pointer whose two low bits say whether it points at
        /// the type context descriptor itself or at a slot that holds it.
        private static func descriptor(record: UnsafeRawPointer) -> UnsafeRawPointer? {
            guard let target = unsafe relative(record, mask: 3) else { return nil }
            switch unsafe record.loadUnaligned(as: Int32.self) & 3 {
            case 0: return unsafe target
            case 1: return unsafe swt_loadTypeDescriptor(indirectSlot: target)
            default: return nil
            }
        }

        /// The head of a type context descriptor is four 32-bit fields: its flags, its parent,
        /// its name and its metadata access function.
        private static func type(record: UnsafeRawPointer, nameContaining needle: [UInt8]) -> Any.Type? {
            guard let descriptor = unsafe descriptor(record: record) else { return nil }

            // A generic type has no metadata without its arguments.
            let flags = unsafe descriptor.loadUnaligned(as: UInt32.self)
            guard flags & 0x80 == 0 else { return nil }

            guard let name = unsafe relative(descriptor + 8),
                unsafe contains(cString: name, needle)
            else { return nil }

            let field = unsafe descriptor + 12
            #if arch(wasm32)
                // WebAssembly stores the function's address itself.
                let raw = UInt(unsafe field.loadUnaligned(as: UInt32.self))
                guard let access = unsafe UnsafeRawPointer(bitPattern: raw) else { return nil }
            #else
                guard let access = unsafe relative(field) else { return nil }
            #endif

            guard let metadata = unsafe swt_callMetadataAccess(function: access) else { return nil }
            return unsafe unsafeBitCast(metadata, to: Any.Type.self)
        }

        /// Whether the NUL-terminated string at `string` contains `needle`; an empty needle is in every string.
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
