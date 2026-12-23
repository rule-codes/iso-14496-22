public import Geometry

extension ISO.`14496`.`22`.FontFile {

    public func kerning(left: UInt16, right: UInt16) throws(ParsingError) -> Geometry<Double, ISO.`14496`.`22`.Unit>.Dx {
        if let pair = try gpos?.pair(first: left, second: right) {
            return .quantized(Double(pair.first.xAdvance))
        }
        return try kern?.adjustment(left: left, right: right) ?? .quantized(0)
    }
}
