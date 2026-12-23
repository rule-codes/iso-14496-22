public import Byte

extension ISO.`14496`.`22` {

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

        public let ulCodePageRange1: UInt32?

        public let ulCodePageRange2: UInt32?

        public let sxHeight: Int16?

        public let sCapHeight: Int16?

        public let usDefaultChar: UInt16?

        public let usBreakChar: UInt16?

        public let usMaxContext: UInt16?

        public let usLowerOpticalPointSize: UInt16?

        public let usUpperOpticalPointSize: UInt16?

        public init(
            version: UInt16,
            xAvgCharWidth: Int16,
            usWeightClass: UInt16,
            usWidthClass: UInt16,
            fsType: Embedding,
            ySubscriptXSize: Int16,
            ySubscriptYSize: Int16,
            ySubscriptXOffset: Int16,
            ySubscriptYOffset: Int16,
            ySuperscriptXSize: Int16,
            ySuperscriptYSize: Int16,
            ySuperscriptXOffset: Int16,
            ySuperscriptYOffset: Int16,
            yStrikeoutSize: Int16,
            yStrikeoutPosition: Int16,
            sFamilyClass: Int16,
            panose: [UInt8],
            ulUnicodeRange1: UInt32,
            ulUnicodeRange2: UInt32,
            ulUnicodeRange3: UInt32,
            ulUnicodeRange4: UInt32,
            achVendID: Tag,
            fsSelection: Selection,
            usFirstCharIndex: UInt16,
            usLastCharIndex: UInt16,
            sTypoAscender: Int16,
            sTypoDescender: Int16,
            sTypoLineGap: Int16,
            usWinAscent: UInt16,
            usWinDescent: UInt16,
            ulCodePageRange1: UInt32? = nil,
            ulCodePageRange2: UInt32? = nil,
            sxHeight: Int16? = nil,
            sCapHeight: Int16? = nil,
            usDefaultChar: UInt16? = nil,
            usBreakChar: UInt16? = nil,
            usMaxContext: UInt16? = nil,
            usLowerOpticalPointSize: UInt16? = nil,
            usUpperOpticalPointSize: UInt16? = nil
        ) {
            self.version = version
            self.xAvgCharWidth = xAvgCharWidth
            self.usWeightClass = usWeightClass
            self.usWidthClass = usWidthClass
            self.fsType = fsType
            self.ySubscriptXSize = ySubscriptXSize
            self.ySubscriptYSize = ySubscriptYSize
            self.ySubscriptXOffset = ySubscriptXOffset
            self.ySubscriptYOffset = ySubscriptYOffset
            self.ySuperscriptXSize = ySuperscriptXSize
            self.ySuperscriptYSize = ySuperscriptYSize
            self.ySuperscriptXOffset = ySuperscriptXOffset
            self.ySuperscriptYOffset = ySuperscriptYOffset
            self.yStrikeoutSize = yStrikeoutSize
            self.yStrikeoutPosition = yStrikeoutPosition
            self.sFamilyClass = sFamilyClass
            self.panose = panose
            self.ulUnicodeRange1 = ulUnicodeRange1
            self.ulUnicodeRange2 = ulUnicodeRange2
            self.ulUnicodeRange3 = ulUnicodeRange3
            self.ulUnicodeRange4 = ulUnicodeRange4
            self.achVendID = achVendID
            self.fsSelection = fsSelection
            self.usFirstCharIndex = usFirstCharIndex
            self.usLastCharIndex = usLastCharIndex
            self.sTypoAscender = sTypoAscender
            self.sTypoDescender = sTypoDescender
            self.sTypoLineGap = sTypoLineGap
            self.usWinAscent = usWinAscent
            self.usWinDescent = usWinDescent
            self.ulCodePageRange1 = ulCodePageRange1
            self.ulCodePageRange2 = ulCodePageRange2
            self.sxHeight = sxHeight
            self.sCapHeight = sCapHeight
            self.usDefaultChar = usDefaultChar
            self.usBreakChar = usBreakChar
            self.usMaxContext = usMaxContext
            self.usLowerOpticalPointSize = usLowerOpticalPointSize
            self.usUpperOpticalPointSize = usUpperOpticalPointSize
        }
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
