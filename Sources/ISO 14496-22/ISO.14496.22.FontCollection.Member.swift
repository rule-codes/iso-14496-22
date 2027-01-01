internal import Byte

extension ISO.`14496`.`22`.FontCollection {

    public struct Member {

        let data: [Byte]

        let directory: Int
    }
}

extension ISO.`14496`.`22`.FontCollection.Member: Swift.Sendable {}
extension ISO.`14496`.`22`.FontCollection.Member: Swift.Equatable {}
extension ISO.`14496`.`22`.FontCollection.Member: Swift.Hashable {}
