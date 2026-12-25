import Product_Macro

extension ISO.`14496`.`22` {

    @Memberwise
    public struct HheaTable: Sendable, Equatable {

        @Default(1) public let majorVersion: UInt16

        @Default(0) public let minorVersion: UInt16

        public let ascender: Int16

        public let descender: Int16

        public let lineGap: Int16

        public let advanceWidthMax: UInt16

        @Default(0) public let minLeftSideBearing: Int16

        @Default(0) public let minRightSideBearing: Int16

        @Default(0) public let xMaxExtent: Int16

        @Default(1) public let caretSlopeRise: Int16

        @Default(0) public let caretSlopeRun: Int16

        @Default(0) public let caretOffset: Int16

        @Default(0) public let reserved1: Int16

        @Default(0) public let reserved2: Int16

        @Default(0) public let reserved3: Int16

        @Default(0) public let reserved4: Int16

        @Default(0) public let metricDataFormat: Int16

        public let numberOfHMetrics: UInt16
    }
}

extension ISO.`14496`.`22`.HheaTable: Swift.Hashable {}
