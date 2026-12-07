#if Dependency
    public import Dependency

    extension __DependencyValues {

        public var date: __DependencyGenerator.Date {
            get { self[__DependencyGenerator.Date.self] }
            set { self[__DependencyGenerator.Date.self] = newValue }
        }
    }
#endif
