public import Byte

extension ISO.`14496`.`22` {

    public struct CFF: Sendable, Equatable {

        public let data: [Byte]

        public init(data: [Byte]) {
            self.data = data
        }
    }
}

extension ISO.`14496`.`22`.CFF: Swift.Hashable {}
