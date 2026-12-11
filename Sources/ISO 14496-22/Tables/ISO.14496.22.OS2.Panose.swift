extension ISO.`14496`.`22`.OS2 {

    public struct Panose: Sendable, Hashable {

        public let bFamilyType: UInt8

        public let bSerifStyle: UInt8

        public let bWeight: UInt8

        public let bProportion: UInt8

        public let bContrast: UInt8

        public let bStrokeVariation: UInt8

        public let bArmStyle: UInt8

        public let bLetterform: UInt8

        public let bMidline: UInt8

        public let bXHeight: UInt8
    }
}

extension ISO.`14496`.`22`.OS2.Panose {

    public init(_ digits: [UInt8]) {
        func digit(_ position: Int) -> UInt8 {
            position < digits.count ? digits[position] : 0
        }
        self.bFamilyType = digit(0)
        self.bSerifStyle = digit(1)
        self.bWeight = digit(2)
        self.bProportion = digit(3)
        self.bContrast = digit(4)
        self.bStrokeVariation = digit(5)
        self.bArmStyle = digit(6)
        self.bLetterform = digit(7)
        self.bMidline = digit(8)
        self.bXHeight = digit(9)
    }

    public var isMonospaced: Bool {
        bFamilyType == 2 && bProportion == 9
    }
}

extension ISO.`14496`.`22`.OS2 {

    public var classification: Panose {
        Panose(panose)
    }
}
