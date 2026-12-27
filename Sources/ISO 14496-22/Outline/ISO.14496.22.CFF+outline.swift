public import Geometry

extension ISO.`14496`.`22`.CFF {

    public func outline(for glyphIndex: UInt16) throws(ISO.`14496`.`22`.Outline.Error) -> Geometry<Double, ISO.`14496`.`22`.Unit>.Path {
        let bytes = ISO.`14496`.`22`.Bytes(data)
        let major = try bytes.u8(0, or: ISO.`14496`.`22`.Outline.Error.malformed)
        guard major == 1 else { throw major == 2 ? .unsupported(.cff2) : .malformed }
        let names = try Index(bytes.from(try bytes.u8(2, or: ISO.`14496`.`22`.Outline.Error.malformed)))
        let tops = try Index(names.rest)
        let strings = try Index(tops.rest)
        let global = try Index(strings.rest)
        let top = try Dictionary(try tops.object(0))

        guard top.offset(Dictionary.charstringType) ?? 2 == 2 else { throw .malformed }
        guard let charStringsOffset = top.offset(Dictionary.charStrings) else { throw .malformed }
        let charStrings = try Index(bytes.from(charStringsOffset))
        guard glyphIndex < charStrings.count else { throw .glyph(glyphIndex) }

        var fontDictionary = top
        if let arrayOffset = top.offset(Dictionary.fontArray) {
            guard let selectOffset = top.offset(Dictionary.fontSelect) else { throw .malformed }
            let fonts = try Index(bytes.from(arrayOffset))
            let selected = try Self.fontIndex(bytes.from(selectOffset), glyph: glyphIndex)
            fontDictionary = try Dictionary(try fonts.object(selected))
        }

        var local: Index?
        if let entry = fontDictionary.entries[Dictionary.private] {
            guard entry.count == 2, let used = bytes.part(at: entry[1], count: entry[0]) else { throw .malformed }
            if let subroutines = try Dictionary(used).offset(Dictionary.subroutines) {
                local = try Index(bytes.from(entry[1]).from(subroutines))
            }
        }

        var charstring = Charstring(global: global, local: local)
        try charstring.run(try charStrings.object(Int(glyphIndex)), depth: 0)
        guard charstring.ended else { throw .malformed }
        return .init(subpaths: charstring.subpaths)
    }

    private static func fontIndex(_ select: ISO.`14496`.`22`.Bytes, glyph: UInt16) throws(ISO.`14496`.`22`.Outline.Error) -> Int {
        switch try select.u8(0, or: ISO.`14496`.`22`.Outline.Error.malformed) {
        case 0:
            return try select.u8(1 + Int(glyph), or: ISO.`14496`.`22`.Outline.Error.malformed)

        case 3:
            let count: UInt16 = try select.integer(at: 1, or: ISO.`14496`.`22`.Outline.Error.malformed)
            let match = try select.from(3).search(Int(glyph), count: count, size: 3) { record throws(ISO.`14496`.`22`.Outline.Error) in
                (try record.u16(0, or: ISO.`14496`.`22`.Outline.Error.malformed), try record.u16(3, or: ISO.`14496`.`22`.Outline.Error.malformed) - 1)
            }
            guard let match else { throw .malformed }
            return try match.record.u8(2, or: ISO.`14496`.`22`.Outline.Error.malformed)

        default:
            throw .malformed
        }
    }
}
