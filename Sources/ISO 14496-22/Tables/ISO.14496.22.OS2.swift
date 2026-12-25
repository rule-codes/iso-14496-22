public import Byte
import Product_Macro

extension ISO.`14496`.`22` {

    @Memberwise
    public struct OS2: Sendable, Equatable {

        public let version: UInt16

        public let xAvgCharWidth: Int16

        public let usWeightClass: UInt16

        public let usWidthClass: UInt16

        public let fsType: Embedding

        public let ySubscriptXSize: Int16

        public let ySubscriptYSize: Int16

        public let ySubscriptXOffset: Int16

        public let ySubscriptYOffset: Int16

        public let ySuperscriptXSize: Int16

        public let ySuperscriptYSize: Int16

        public let ySuperscriptXOffset: Int16

        public let ySuperscriptYOffset: Int16

        public let yStrikeoutSize: Int16

        public let yStrikeoutPosition: Int16

        public let sFamilyClass: Int16

        public let panose: [UInt8]

        public let ulUnicodeRange1: UInt32

        public let ulUnicodeRange2: UInt32

        public let ulUnicodeRange3: UInt32

        public let ulUnicodeRange4: UInt32

        public let achVendID: Tag

        public let fsSelection: Selection

        public let usFirstCharIndex: UInt16

        public let usLastCharIndex: UInt16

        public let sTypoAscender: Int16

        public let sTypoDescender: Int16

        public let sTypoLineGap: Int16

        public let usWinAscent: UInt16

        public let usWinDescent: UInt16

        @Default(nil) public let ulCodePageRange1: UInt32?

        @Default(nil) public let ulCodePageRange2: UInt32?

        @Default(nil) public let sxHeight: Int16?

        @Default(nil) public let sCapHeight: Int16?

        @Default(nil) public let usDefaultChar: UInt16?

        @Default(nil) public let usBreakChar: UInt16?

        @Default(nil) public let usMaxContext: UInt16?

        @Default(nil) public let usLowerOpticalPointSize: UInt16?

        @Default(nil) public let usUpperOpticalPointSize: UInt16?
    }
}

extension ISO.`14496`.`22`.OS2 {

    static func size(version: UInt16) -> Int {
        switch version {
        case 0: 78
        case 1: 86
        case 2, 3, 4: 96
        default: 100
        }
    }

    public init(data: [Byte]) throws(ISO.`14496`.`22`.FontFile.ParsingError) {
        let bytes = ISO.`14496`.`22`.Bytes(data)
        let version = UInt16(try bytes.u16(0, or: ISO.`14496`.`22`.FontFile.ParsingError.invalidData("OS/2 table too small for its version")))
        guard bytes.has(Self.size(version: version), at: 0) else {
            throw .invalidData("OS/2 version \(version) table too small: \(data.count) of \(Self.size(version: version)) bytes")
        }
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("OS/2 table too small for its version")
        func i16(_ offset: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Int16 {
            Int16(truncatingIfNeeded: try bytes.i16(offset, or: truncated))
        }
        func u16(_ offset: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> UInt16 {
            UInt16(truncatingIfNeeded: try bytes.u16(offset, or: truncated))
        }
        func u32(_ offset: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> UInt32 {
            UInt32(truncatingIfNeeded: try bytes.u32(offset, or: truncated))
        }
        let panose = data[32..<42].map(\.underlying)
        try self.init(
            version: version,
            xAvgCharWidth: i16(2),
            usWeightClass: u16(4),
            usWidthClass: u16(6),
            fsType: Embedding(rawValue: u16(8)),
            ySubscriptXSize: i16(10),
            ySubscriptYSize: i16(12),
            ySubscriptXOffset: i16(14),
            ySubscriptYOffset: i16(16),
            ySuperscriptXSize: i16(18),
            ySuperscriptYSize: i16(20),
            ySuperscriptXOffset: i16(22),
            ySuperscriptYOffset: i16(24),
            yStrikeoutSize: i16(26),
            yStrikeoutPosition: i16(28),
            sFamilyClass: i16(30),
            panose: panose,
            ulUnicodeRange1: u32(42),
            ulUnicodeRange2: u32(46),
            ulUnicodeRange3: u32(50),
            ulUnicodeRange4: u32(54),
            achVendID: ISO.`14496`.`22`.Tag(value: u32(58)),
            fsSelection: Selection(rawValue: u16(62)),
            usFirstCharIndex: u16(64),
            usLastCharIndex: u16(66),
            sTypoAscender: i16(68),
            sTypoDescender: i16(70),
            sTypoLineGap: i16(72),
            usWinAscent: u16(74),
            usWinDescent: u16(76),
            ulCodePageRange1: version >= 1 ? u32(78) : nil,
            ulCodePageRange2: version >= 1 ? u32(82) : nil,
            sxHeight: version >= 2 ? i16(86) : nil,
            sCapHeight: version >= 2 ? i16(88) : nil,
            usDefaultChar: version >= 2 ? u16(90) : nil,
            usBreakChar: version >= 2 ? u16(92) : nil,
            usMaxContext: version >= 2 ? u16(94) : nil,
            usLowerOpticalPointSize: version >= 5 ? u16(96) : nil,
            usUpperOpticalPointSize: version >= 5 ? u16(98) : nil
        )
    }
}

extension ISO.`14496`.`22`.OS2: Swift.Hashable {}
