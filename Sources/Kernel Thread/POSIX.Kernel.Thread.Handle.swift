#if !os(Windows)
    extension POSIX.Kernel.Thread.Handle {

        @inlinable
        public consuming func join(_ join: Join) throws(POSIX.Kernel.Thread.Error) {
            switch join {
            case .checked:
                precondition(
                    isCurrent == false,
                    "Kernel.Thread.Handle.join(.checked) called from the thread being joined - this would deadlock"
                )
            }
            try self.join()
        }

        @available(*, deprecated, message: "rewrite: join(.checked)")
        @inlinable
        public consuming func joinChecked() throws(POSIX.Kernel.Thread.Error) {
            try join(.checked)
        }
    }
#endif
