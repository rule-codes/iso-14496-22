extension ISO.`14496`.`22`.GPOS {

    public struct Value: Sendable, Hashable {

        public var xPlacement: Int32

        public var yPlacement: Int32

        public var xAdvance: Int32

        public var yAdvance: Int32

        public init(xPlacement: Int32 = 0, yPlacement: Int32 = 0, xAdvance: Int32 = 0, yAdvance: Int32 = 0) {
            self.xPlacement = xPlacement
            self.yPlacement = yPlacement
            self.xAdvance = xAdvance
            self.yAdvance = yAdvance
        }
    }
}

extension ISO.`14496`.`22`.GPOS.Value {

    public static var zero: Self {
        .init()
    }

    static func size(format: Int) -> Int {
        (format & 0xFF).nonzeroBitCount * 2
    }

    init(_ record: inout ISO.`14496`.`22`.Bytes, format: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) {
        self.init()
        for bit in 0..<8 where format & (1 << bit) != 0 {
            let field: Int16 = try record.next(or: ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS value record extends beyond table"))
            switch bit {
            case 0: xPlacement = Int32(field)
            case 1: yPlacement = Int32(field)
            case 2: xAdvance = Int32(field)
            case 3: yAdvance = Int32(field)
            default: break
            }
        }
    }

    mutating func add(_ other: Self) {
        xPlacement &+= other.xPlacement
        yPlacement &+= other.yPlacement
        xAdvance &+= other.xAdvance
        yAdvance &+= other.yAdvance
    }
}
