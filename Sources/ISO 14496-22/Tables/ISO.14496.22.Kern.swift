public import Byte
public import Geometry

extension ISO.`14496`.`22` {

    public struct Kern: Sendable, Equatable {

        public let data: [Byte]

        public init(data: [Byte]) {
            self.data = data
        }
    }
}

extension ISO.`14496`.`22`.Kern {

    public func adjustment(left: UInt16, right: UInt16) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Geometry<Double, ISO.`14496`.`22`.Unit>.Dx {
        let bytes = ISO.`14496`.`22`.Bytes(data)
        let header = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("kern header too small")
        guard try bytes.u16(0, or: header) == 0 else {
            throw .unsupportedFormat("kern version other than 0")
        }
        let tableCount = try bytes.u16(2, or: header)
        var table = bytes.from(4)
        var total = 0.0
        for _ in 0..<tableCount {
            let length = try table.u16(2, or: ISO.`14496`.`22`.FontFile.ParsingError.invalidData("kern subtable header too small"))
            let coverage = try table.u16(4, or: ISO.`14496`.`22`.FontFile.ParsingError.invalidData("kern subtable header too small"))
            var extent = length
            var value: Int?
            switch coverage >> 8 {
            case 0:
                let pairCount: UInt16 = try table.integer(at: 6, or: ISO.`14496`.`22`.FontFile.ParsingError.invalidData("kern format 0 header too small"))
                extent = max(length, 14 + Int(pairCount) * 6)
                guard let pairs = table.part(at: 14, count: Int(pairCount) * 6) else { throw .invalidData("kern format 0 pairs extend beyond table") }
                value = try Self.pair(pairs, count: pairCount, key: Int(left) << 16 | Int(right))

            case 2:
                guard length >= 14, let classes = table.part(at: 0, count: length) else { throw .invalidData("kern format 2 extends beyond table") }
                value = try Self.classes(classes, left: Int(left), right: Int(right))

            default:
                break
            }
            if let value, coverage & 0x0001 != 0, coverage & 0x0004 == 0 {
                if coverage & 0x0002 != 0 {
                    total = max(total, Double(value))
                } else if coverage & 0x0008 != 0 {
                    total = Double(value)
                } else {
                    total += Double(value)
                }
            }
            guard extent >= 6 else { throw .invalidData("kern subtable length too small") }
            table = table.from(extent)
        }
        return .quantized(total)
    }

    private static func pair(_ pairs: ISO.`14496`.`22`.Bytes, count: UInt16, key: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Int? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("kern pair extends beyond table")
        let match = try pairs.search(key, count: count, size: 6) { record throws(ISO.`14496`.`22`.FontFile.ParsingError) in
            let candidate = try record.u32(0, or: truncated)
            return (candidate, candidate)
        }
        return try match?.record.i16(4, or: truncated)
    }

    private static func classes(_ table: ISO.`14496`.`22`.Bytes, left: Int, right: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Int? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("kern format 2 extends beyond table")
        let leftTable = table.from(try table.u16(8, or: truncated))
        let rightTable = table.from(try table.u16(10, or: truncated))
        let array = try table.u16(12, or: truncated)
        guard let row = try entry(leftTable, glyph: left) else { return nil }
        let position = Int(row) + Int(try entry(rightTable, glyph: right) ?? 0)
        guard position >= array, let value = table.part(at: position, count: 2) else { return nil }
        return try value.i16(0, or: truncated)
    }

    private static func entry(_ table: ISO.`14496`.`22`.Bytes, glyph: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> UInt16? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("kern format 2 class table extends beyond table")
        let first = try table.u16(0, or: truncated)
        let count = try table.u16(2, or: truncated)
        guard glyph >= first, glyph - first < count else { return nil }
        return try table.integer(at: 4 + (glyph - first) * 2, or: truncated)
    }
}

extension ISO.`14496`.`22`.Kern: Swift.Hashable {}
