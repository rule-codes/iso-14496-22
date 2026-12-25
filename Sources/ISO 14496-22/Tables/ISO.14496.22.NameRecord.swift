import Product_Macro

extension ISO.`14496`.`22` {

    @Memberwise
    public struct NameRecord: Sendable, Equatable {
        public let platformID: PlatformID

        public let encodingID: UInt16

        public let languageID: UInt16

        public let nameID: NameID

        public let length: UInt16

        public let stringOffset: UInt16
    }
}

extension ISO.`14496`.`22`.NameRecord: Swift.Hashable {}
