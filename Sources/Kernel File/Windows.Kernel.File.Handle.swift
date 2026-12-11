#if os(Windows)

    extension Windows.Kernel.File.Handle {

        public init(
            descriptor: consuming Windows.Kernel.File.Descriptor,
            mode direct: Windows.Kernel.File.Direct.Mode.Resolved,
            requirements: Windows.Kernel.File.Direct.Requirements
        ) {
            self.init(descriptor: descriptor, direct: direct, requirements: requirements)
        }
    }

#endif
