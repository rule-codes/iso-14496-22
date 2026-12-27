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
        var digits = digits.makeIterator()
        self.bFamilyType = digits.next() ?? 0
        self.bSerifStyle = digits.next() ?? 0
        self.bWeight = digits.next() ?? 0
        self.bProportion = digits.next() ?? 0
        self.bContrast = digits.next() ?? 0
        self.bStrokeVariation = digits.next() ?? 0
        self.bArmStyle = digits.next() ?? 0
        self.bLetterform = digits.next() ?? 0
        self.bMidline = digits.next() ?? 0
        self.bXHeight = digits.next() ?? 0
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
