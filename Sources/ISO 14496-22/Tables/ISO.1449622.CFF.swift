public import Byte

extension ISO.`1449622` {

    public struct CFF: Sendable, Equatable {

        public let data: [Byte]

        public init(data: [Byte]) {
            self.data = data
        }
    }
}

extension ISO.`1449622`.CFF: Swift.Hashable {}
