public import Byte

extension ISO.`14496`.`22` {

    public struct FontCollection {

        public let fonts: [Member]
    }
}

extension ISO.`14496`.`22`.FontCollection {

    public init(data: [Byte]) throws(ISO.`14496`.`22`.FontFile.ParsingError) {
        let bytes = ISO.`14496`.`22`.Bytes(data)
        let small = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("Font collection header extends beyond file")

        let tag: UInt32 = try bytes.integer(at: 0, or: small)
        guard tag == 0x7474_6366 else {
            throw .invalidData("Not a font collection")
        }
        let version: UInt16 = try bytes.integer(at: 4, or: small)
        guard version == 1 || version == 2 else {
            throw .unsupportedFormat("font collection version \(version)")
        }
        let count = try bytes.u32(8, or: small)
        guard count <= bytes.count / 4, var offsets = bytes.part(at: 12, count: count * 4) else { throw small }

        var fonts: [Member] = []
        fonts.reserveCapacity(count)
        while !offsets.isEmpty {
            let offset: UInt32 = try offsets.next(or: small)
            fonts.append(Member(data: data, directory: Int(offset)))
        }
        self.fonts = fonts
    }
}

extension ISO.`14496`.`22`.FontCollection: Swift.Sendable {}
extension ISO.`14496`.`22`.FontCollection: Swift.Equatable {}
extension ISO.`14496`.`22`.FontCollection: Swift.Hashable {}
