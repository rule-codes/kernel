#if !os(Windows)
    extension POSIX.Kernel.Thread.Handle {

        @inlinable
        public consuming func join(_ join: Join) throws(POSIX.Kernel.Thread.Error) {
            switch join {
            case .checked:
                guard !isCurrent else { throw .join(.EDEADLK) }
            }
            try self.join()
        }
    }
#endif
