public import Byte

extension ISO.`1449622` {

    public struct GPOS: Sendable, Equatable {

        public let data: [Byte]

        public init(data: [Byte]) {
            self.data = data
        }
    }
}

extension ISO.`1449622`.GPOS: Swift.Hashable {}
