public import Tagged

extension Kernel.Completion {

    public enum Buffer {}
}

extension Kernel.Completion.Buffer {

    public typealias Group = Tagged<Kernel.Completion.Buffer, UInt16>
}
