extension POSIX.Kernel.Thread.Handle {

    /// How `join(_:)` joins.
    public enum Join: Sendable {

        /// Stop the process with a precondition failure when the calling thread is the thread
        /// being joined, which would deadlock.
        case checked
    }
}
