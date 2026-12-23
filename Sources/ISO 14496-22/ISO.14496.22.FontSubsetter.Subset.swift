public import Byte

extension ISO.`14496`.`22`.FontSubsetter {

    public struct Subset: Sendable {

        public let data: [Byte]

        public let renumbering: [UInt16: UInt16]
    }
}

extension ISO.`14496`.`22`.FontSubsetter.Subset: Swift.Equatable {}
extension ISO.`14496`.`22`.FontSubsetter.Subset: Swift.Hashable {}
