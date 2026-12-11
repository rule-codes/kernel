#if RFC9562
    public import IETF_RFC_4122
    public import Random

    extension IETF.RFC.`4122`.UUID {

        public static func v4() throws(Random.Error) -> Self {
            try unsafe v4(fillRandom: { (buffer: UnsafeMutableRawBufferPointer) throws(Random.Error) in
                var bytes = unsafe buffer.mutableBytes
                try Random.fill(&bytes)
            })
        }
    }
#endif
