#if RFC9562
    public import IETF_RFC_9562
    internal import Random

    extension IETF.RFC.`9562`.UUID {

        public static func v4() -> Self {
            unsafe v4(fillRandom: { (buffer: UnsafeMutableRawBufferPointer) in
                var bytes = unsafe buffer.mutableBytes
                var source = Random.System()
                source.fill(&bytes)
            })
        }

        public static func v7(at timestamp: IETF.RFC.`9562`.Timestamp) -> Self {
            unsafe v7(
                timestamp: timestamp,
                fillRandom: { (buffer: UnsafeMutableRawBufferPointer) in
                    var bytes = unsafe buffer.mutableBytes
                    var source = Random.System()
                    source.fill(&bytes)
                }
            )
        }
    }
#endif
