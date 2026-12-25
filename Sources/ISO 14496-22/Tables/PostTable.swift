import Product_Macro

extension ISO.`14496`.`22` {
    @Memberwise
    public struct PostTable: Sendable, Equatable {
        public let version: Fixed

        public let italicAngle: Double

        public let underlinePosition: Int16

        public let underlineThickness: Int16

        public let isFixedPitch: Bool

        @Default(0) public let minMemType42: UInt32

        @Default(0) public let maxMemType42: UInt32

        @Default(0) public let minMemType1: UInt32

        @Default(0) public let maxMemType1: UInt32

        @Default(nil) public let glyphNames: [String]?
    }
}

extension ISO.`14496`.`22`.PostTable: Swift.Hashable {}
