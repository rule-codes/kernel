#if RFC9562
    public import IETF_RFC_9562
    public import Random

    extension IETF.RFC.`9562`.UUID {

        public static func v4() throws(Random.Error) -> Self {
            try unsafe v4(fillRandom: { (buffer: UnsafeMutableRawBufferPointer) throws(Random.Error) in
                var bytes = unsafe buffer.mutableBytes
                try Random.fill(&bytes)
            })
        }

        public static func v7(at timestamp: IETF.RFC.`9562`.Timestamp) throws(Random.Error) -> Self {
            try unsafe v7(
                timestamp: timestamp,
                fillRandom: { (buffer: UnsafeMutableRawBufferPointer) throws(Random.Error) in
                    var bytes = unsafe buffer.mutableBytes
                    try Random.fill(&bytes)
                }
            )
        }
    }
#endif
