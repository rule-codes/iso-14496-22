public import Geometry

extension ISO.`14496`.`22`.CFF {

    public func outline(for glyphIndex: UInt16) throws(ISO.`14496`.`22`.Outline.Error) -> Geometry<Double, ISO.`14496`.`22`.Unit>.Path {
        let bytes = ISO.`14496`.`22`.Bytes(data)
        guard let version = Version(rawValue: try bytes.u8(0, or: ISO.`14496`.`22`.Outline.Error.malformed)) else { throw .malformed }
        let header = bytes.from(try bytes.u8(2, or: ISO.`14496`.`22`.Outline.Error.malformed))
        let top: Dictionary
        let global: Index
        switch version {
        case .one:
            let tops = try Index(try Index(header, version: version).rest, version: version)
            let strings = try Index(tops.rest, version: version)
            top = try Dictionary(try tops.object(0), version: version)
            global = try Index(strings.rest, version: version)

        case .two:
            let size = try bytes.u16(3, or: ISO.`14496`.`22`.Outline.Error.malformed)
            guard let used = header.part(at: 0, count: size) else { throw .malformed }
            top = try Dictionary(used, version: version)
            global = try Index(header.from(size), version: version)
        }

        guard top.offset(Dictionary.charstringType) ?? 2 == 2 else { throw .malformed }
        guard let charStringsOffset = top.offset(Dictionary.charStrings) else { throw .malformed }
        let charStrings = try Index(bytes.from(charStringsOffset), version: version)
        guard glyphIndex < charStrings.count else { throw .glyph(glyphIndex) }

        let fontDictionary = try Self.fontDictionary(top, in: bytes, glyph: glyphIndex, version: version)
        var local: Index?
        var variationIndex = 0
        if let entry = fontDictionary.entries[Dictionary.private] {
            guard entry.count == 2, let used = bytes.part(at: entry[1], count: entry[0]) else { throw .malformed }
            let values = try Dictionary(used, version: version)
            if let subroutines = values.offset(Dictionary.subroutines) {
                local = try Index(bytes.from(entry[1]).from(subroutines), version: version)
            }
            variationIndex = values.offset(Dictionary.variationIndex) ?? 0
        }

        let variations = try top.offset(Dictionary.variationStore).map { offset throws(ISO.`14496`.`22`.Outline.Error) in
            try Variations(bytes.from(offset))
        }
        var charstring = Charstring(version: version, global: global, local: local, variations: variations, variationIndex: variationIndex)
        return .init(subpaths: try charstring.outline(try charStrings.object(Int(glyphIndex))))
    }

    private static func fontDictionary(
        _ top: Dictionary,
        in bytes: ISO.`14496`.`22`.Bytes,
        glyph: UInt16,
        version: Version
    ) throws(ISO.`14496`.`22`.Outline.Error) -> Dictionary {
        guard let arrayOffset = top.offset(Dictionary.fontArray) else {
            guard version == .one else { throw .malformed }
            return top
        }
        let fonts = try Index(bytes.from(arrayOffset), version: version)
        if let selectOffset = top.offset(Dictionary.fontSelect) {
            let selected = try fontIndex(bytes.from(selectOffset), glyph: glyph, version: version)
            return try Dictionary(try fonts.object(selected), version: version)
        }
        guard version == .two, fonts.count == 1 else { throw .malformed }
        return try Dictionary(try fonts.object(0), version: version)
    }

    private static func fontIndex(_ select: ISO.`14496`.`22`.Bytes, glyph: UInt16, version: Version) throws(ISO.`14496`.`22`.Outline.Error) -> Int {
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

        case 4 where version == .two:
            guard let count = UInt16(exactly: try select.size(1, or: ISO.`14496`.`22`.Outline.Error.malformed)) else { throw .malformed }
            let match = try select.from(5).search(Int(glyph), count: count, size: 6) { record throws(ISO.`14496`.`22`.Outline.Error) in
                (try record.size(0, or: ISO.`14496`.`22`.Outline.Error.malformed), try record.size(6, or: ISO.`14496`.`22`.Outline.Error.malformed) - 1)
            }
            guard let match else { throw .malformed }
            return try match.record.u16(4, or: ISO.`14496`.`22`.Outline.Error.malformed)

        default:
            throw .malformed
        }
    }
}
