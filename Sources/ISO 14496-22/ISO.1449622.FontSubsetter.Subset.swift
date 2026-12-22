public import Byte

extension ISO.`1449622`.FontSubsetter {

    public struct Subset: Sendable {

        public let data: [Byte]

        public let renumbering: [UInt16: UInt16]
    }
}

extension ISO.`1449622`.FontSubsetter.Subset: Swift.Equatable {}
extension ISO.`1449622`.FontSubsetter.Subset: Swift.Hashable {}
