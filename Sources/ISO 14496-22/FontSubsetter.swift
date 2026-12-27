internal import Binary
public import Byte

extension ISO.`14496`.`22` {

    public struct FontSubsetter: Sendable {

        public let fontFile: FontFile

        public init(fontFile: FontFile) {
            self.fontFile = fontFile
        }
    }
}

extension ISO.`14496`.`22`.FontSubsetter {

    public func subset(characters: Set<Character>) throws(SubsetError) -> [Byte] {
        var glyphs = Set<UInt16>()
        for codePoint in Self.codePoints(of: characters) {
            if let glyphID = fontFile.cmap.glyphIndex(for: codePoint) {
                glyphs.insert(glyphID)
            }
        }
        return try subset(glyphs: glyphs, characters: characters).data
    }

    public func subset(
        glyphs: Set<UInt16>,
        characters: Set<Character> = []
    ) throws(SubsetError) -> Subset {
        guard let loca = fontFile.loca, let glyf = fontFile.glyf else {
            throw SubsetError.missingTables(
                "Font missing loca/glyf tables (CFF fonts not supported)"
            )
        }

        var requiredGlyphs = glyphs

        requiredGlyphs.insert(0)

        var processed = Set<UInt16>()
        var toProcess = Array(requiredGlyphs)

        while let glyphID = toProcess.popLast() {
            guard !processed.contains(glyphID) else { continue }
            processed.insert(glyphID)

            if let range = loca.glyphRange(for: glyphID) {
                let components = glyf.componentGlyphIDs(start: range.start, end: range.end)
                for component in components {
                    if !processed.contains(component) {
                        requiredGlyphs.insert(component)
                        toProcess.append(component)
                    }
                }
            }
        }

        let sortedGlyphs = requiredGlyphs.sorted()
        let numGlyphs: UInt16 = try fitted(sortedGlyphs.count, "The number of glyphs")

        var oldToNew = [UInt16: UInt16]()
        for (newIndex, oldIndex) in zip(0..<numGlyphs, sortedGlyphs) {
            oldToNew[oldIndex] = newIndex
        }

        let (newGlyfData, newLocaOffsets) = try buildGlyfAndLoca(
            sortedGlyphs: sortedGlyphs,
            oldToNew: oldToNew,
            loca: loca,
            glyf: glyf
        )

        return Subset(
            data: try buildSubsetFont(
                numGlyphs: numGlyphs,
                sortedGlyphs: sortedGlyphs,
                oldToNew: oldToNew,
                newGlyfData: newGlyfData,
                newLocaOffsets: newLocaOffsets,
                characters: characters
            ),
            renumbering: oldToNew
        )
    }
}

extension ISO.`14496`.`22`.FontSubsetter {

    private func buildGlyfAndLoca(
        sortedGlyphs: [UInt16],
        oldToNew: [UInt16: UInt16],
        loca: ISO.`14496`.`22`.LocaTable,
        glyf: ISO.`14496`.`22`.GlyfTable
    ) throws(SubsetError) -> (glyfData: [Byte], locaOffsets: [UInt32]) {
        var newGlyfData = [Byte]()
        var newLocaOffsets = [UInt32]()

        for oldGlyphID in sortedGlyphs {
            newLocaOffsets.append(try fitted(newGlyfData.count, "The size of the glyf table"))

            guard let range = loca.glyphRange(for: oldGlyphID),
                let glyph = ISO.`14496`.`22`.Bytes(glyf.data).part(at: Int(range.start), count: Int(range.end) - Int(range.start))
            else { continue }

            if ISO.`14496`.`22`.GlyfTable.isComposite(glyph) {
                appendCompositeGlyph(glyph, oldToNew: oldToNew, to: &newGlyfData)
            } else {
                newGlyfData.append(contentsOf: glyph.storage)
            }

            if newGlyfData.count % 2 != 0 {
                newGlyfData.append(Byte(bitPattern: 0))
            }
        }

        newLocaOffsets.append(try fitted(newGlyfData.count, "The size of the glyf table"))

        return (newGlyfData, newLocaOffsets)
    }

    private func appendCompositeGlyph(_ glyph: ISO.`14496`.`22`.Bytes, oldToNew: [UInt16: UInt16], to data: inout [Byte]) {
        data.append(contentsOf: glyph.storage.prefix(10))
        var rest = glyph.from(10)
        while let component = ISO.`14496`.`22`.GlyfTable.Component(rest), let glyphID = oldToNew[component.glyph] {
            appendUInt16(&data, component.flags)
            appendUInt16(&data, glyphID)
            data.append(contentsOf: rest.storage.prefix(component.size).dropFirst(4))
            rest = rest.from(component.size)
            if component.isLast { break }
        }
        data.append(contentsOf: rest.storage)
    }

    private func buildSubsetFont(
        numGlyphs: UInt16,
        sortedGlyphs: [UInt16],
        oldToNew: [UInt16: UInt16],
        newGlyfData: [Byte],
        newLocaOffsets: [UInt32],
        characters: Set<Character>
    ) throws(SubsetError) -> [Byte] {
        let useShortLoca = newGlyfData.count <= 0x1FFFF

        return try buildFontFile(
            head: { adjustment in buildHeadTable(useShortLoca: useShortLoca, checksumAdjustment: adjustment) },
            tables: [
                ("hhea", buildHheaTable(numGlyphs: numGlyphs)),
                ("maxp", buildMaxpTable(numGlyphs: numGlyphs)),
                ("hmtx", buildHmtxTable(sortedGlyphs: sortedGlyphs)),
                ("cmap", try buildCmapTable(characters: characters, oldToNew: oldToNew)),
                ("loca", try buildLocaTable(offsets: newLocaOffsets, useShort: useShortLoca)),
                ("glyf", newGlyfData),
                ("post", try buildPostTable()),
                ("name", try buildNameTable()),
            ]
        )
    }

    private func buildFontFile(
        head: (UInt32) -> [Byte],
        tables: [(tag: ISO.`14496`.`22`.Tag, data: [Byte])]
    ) throws(SubsetError) -> [Byte] {
        let numTables: UInt16 = try fitted(tables.count + 1, "The number of tables")

        var directory = [Byte]()
        appendUInt32(&directory, 0x0001_0000)
        appendUInt16(&directory, numTables)
        appendSearchFields(&directory, count: numTables, size: 16)

        let unadjusted = head(0)
        var body = [Byte]()
        var checksum: UInt32 = 0
        for (tag, data) in [("head", unadjusted)] + tables {
            let sum = calculateChecksum(data)
            checksum &+= sum
            appendUInt32(&directory, tag.value)
            appendUInt32(&directory, sum)
            appendUInt32(&directory, try fitted(12 + Int(numTables) * 16 + body.count, "The size of the font"))
            appendUInt32(&directory, try fitted(data.count, "The size of a table"))

            body.append(contentsOf: data)
            while body.count % 4 != 0 {
                body.append(Byte(bitPattern: 0))
            }
        }
        checksum &+= calculateChecksum(directory)

        return directory + head(0xB1B0_AFBA &- checksum) + body.dropFirst(unadjusted.count)
    }

    private func appendSearchFields(_ data: inout [Byte], count: UInt16, size: UInt16) {
        let selector = max(15 - count.leadingZeroBitCount, 0)
        let range = Int(size) << selector
        appendUInt16(&data, UInt16(truncatingIfNeeded: range))
        appendUInt16(&data, UInt16(truncatingIfNeeded: selector))
        appendUInt16(&data, UInt16(truncatingIfNeeded: Int(count) * Int(size) &- range))
    }

    private func buildHeadTable(useShortLoca: Bool, checksumAdjustment: UInt32) -> [Byte] {
        var data = [Byte]()

        let head = fontFile.head

        appendUInt16(&data, head.majorVersion)
        appendUInt16(&data, head.minorVersion)
        appendInt32(
            &data,
            Int32(head.fontRevision.integer) << 16 | Int32(head.fontRevision.fraction)
        )
        appendUInt32(&data, checksumAdjustment)
        appendUInt32(&data, head.magicNumber)
        data.append(contentsOf: head.flags.bytes)
        appendUInt16(&data, head.unitsPerEm)
        appendInt64(&data, head.created)
        appendInt64(&data, head.modified)
        appendInt16(&data, head.xMin)
        appendInt16(&data, head.yMin)
        appendInt16(&data, head.xMax)
        appendInt16(&data, head.yMax)
        data.append(contentsOf: head.macStyle.bytes)
        appendUInt16(&data, head.lowestRecPPEM)
        appendInt16(&data, head.fontDirectionHint)
        appendInt16(&data, useShortLoca ? 0 : 1)
        appendInt16(&data, head.glyphDataFormat)

        return data
    }

    private func buildHheaTable(numGlyphs: UInt16) -> [Byte] {
        var data = [Byte]()

        let hhea = fontFile.hhea

        let numberOfHMetrics = numGlyphs

        appendUInt16(&data, hhea.majorVersion)
        appendUInt16(&data, hhea.minorVersion)
        appendInt16(&data, hhea.ascender)
        appendInt16(&data, hhea.descender)
        appendInt16(&data, hhea.lineGap)
        appendUInt16(&data, hhea.advanceWidthMax)
        appendInt16(&data, hhea.minLeftSideBearing)
        appendInt16(&data, hhea.minRightSideBearing)
        appendInt16(&data, hhea.xMaxExtent)
        appendInt16(&data, hhea.caretSlopeRise)
        appendInt16(&data, hhea.caretSlopeRun)
        appendInt16(&data, hhea.caretOffset)
        appendInt16(&data, 0)
        appendInt16(&data, 0)
        appendInt16(&data, 0)
        appendInt16(&data, 0)
        appendInt16(&data, hhea.metricDataFormat)
        appendUInt16(&data, numberOfHMetrics)

        return data
    }

    private func buildMaxpTable(numGlyphs: UInt16) -> [Byte] {
        var data = [Byte]()

        let maxp = fontFile.maxp

        appendUInt32(&data, 0x0001_0000)
        appendUInt16(&data, numGlyphs)
        appendUInt16(&data, maxp.maxPoints ?? 0)
        appendUInt16(&data, maxp.maxContours ?? 0)
        appendUInt16(&data, maxp.maxCompositePoints ?? 0)
        appendUInt16(&data, maxp.maxCompositeContours ?? 0)
        appendUInt16(&data, maxp.maxZones ?? 2)
        appendUInt16(&data, maxp.maxTwilightPoints ?? 0)
        appendUInt16(&data, maxp.maxStorage ?? 0)
        appendUInt16(&data, maxp.maxFunctionDefs ?? 0)
        appendUInt16(&data, maxp.maxInstructionDefs ?? 0)
        appendUInt16(&data, maxp.maxStackElements ?? 0)
        appendUInt16(&data, maxp.maxSizeOfInstructions ?? 0)
        appendUInt16(&data, maxp.maxComponentElements ?? 0)
        appendUInt16(&data, maxp.maxComponentDepth ?? 0)

        return data
    }

    private func buildHmtxTable(sortedGlyphs: [UInt16]) -> [Byte] {
        var data = [Byte]()

        for oldGlyphID in sortedGlyphs {
            let advanceWidth = fontFile.hmtx.advanceWidth(for: oldGlyphID)
            let lsb = fontFile.hmtx.leftSideBearing(for: oldGlyphID)
            appendUInt16(&data, advanceWidth)
            appendInt16(&data, lsb)
        }

        return data
    }

    private func buildCmapTable(characters: Set<Character>, oldToNew: [UInt16: UInt16]) throws(SubsetError) -> [Byte] {

        var glyphByCodePoint: [UInt32: UInt16] = [:]

        for codePoint in Self.codePoints(of: characters) {
            if let oldGlyph = fontFile.cmap.glyphIndex(for: codePoint),
                let newGlyph = oldToNew[oldGlyph]
            {
                glyphByCodePoint[codePoint] = newGlyph
            }
        }

        let charToGlyph = glyphByCodePoint.map { ($0.key, $0.value) }.sorted { $0.0 < $1.0 }

        var subtables: [(encodingID: UInt16, data: [Byte])] = []
        if let format4 = buildCmapFormat4(charToGlyph: charToGlyph) {
            subtables.append((1, format4))
        }
        if subtables.isEmpty || charToGlyph.contains(where: { $0.0 > 0xFFFF }) {
            subtables.append((10, try buildCmapFormat12(charToGlyph: charToGlyph)))
        }

        var data = [Byte]()

        appendUInt16(&data, 0)
        appendUInt16(&data, try fitted(subtables.count, "The number of cmap subtables"))

        var body = [Byte]()
        for (encodingID, subtable) in subtables {
            appendUInt16(&data, 3)
            appendUInt16(&data, encodingID)
            appendUInt32(&data, try fitted(4 + subtables.count * 8 + body.count, "The size of the cmap table"))
            body.append(contentsOf: subtable)
        }

        return data + body
    }

    private func buildCmapFormat12(charToGlyph: [(UInt32, UInt16)]) throws(SubsetError) -> [Byte] {
        var groups: [(startCode: UInt32, endCode: UInt32, startGlyph: UInt16)] = []
        var open: (startCode: UInt32, endCode: UInt32, startGlyph: UInt16)?

        for (code, glyph) in charToGlyph {
            if let last = open {
                if Int(code) == Int(last.endCode) + 1, Int(glyph) == Int(last.startGlyph) + Int(code) - Int(last.startCode) {
                    open = (last.startCode, code, last.startGlyph)
                    continue
                }
                groups.append(last)
            }
            open = (code, code, glyph)
        }
        if let open { groups.append(open) }

        var data = [Byte]()

        appendUInt16(&data, 12)
        appendUInt16(&data, 0)
        appendUInt32(&data, try fitted(16 + groups.count * 12, "The size of the cmap table"))
        appendUInt32(&data, 0)
        appendUInt32(&data, try fitted(groups.count, "The number of cmap groups"))

        for group in groups {
            appendUInt32(&data, group.startCode)
            appendUInt32(&data, group.endCode)
            appendUInt32(&data, UInt32(group.startGlyph))
        }

        return data
    }

    private func buildCmapFormat4(charToGlyph: [(UInt32, UInt16)]) -> [Byte]? {
        var segments: [(startCode: UInt16, endCode: UInt16, idDelta: UInt16)] = []
        var open: (startCode: UInt16, endCode: UInt16, idDelta: UInt16)?

        for (codePoint, glyph) in charToGlyph {
            guard let code = UInt16(exactly: codePoint) else { break }
            let delta = glyph &- code
            if let last = open {
                if Int(code) == Int(last.endCode) + 1, delta == last.idDelta {
                    open = (last.startCode, code, delta)
                    continue
                }
                segments.append(last)
            }
            open = (code, code, delta)
        }
        if let open { segments.append(open) }

        segments.append((0xFFFF, 0xFFFF, 1))

        guard let segCount = UInt16(exactly: segments.count), let length = UInt16(exactly: 16 + segments.count * 8) else { return nil }

        var data = [Byte]()

        appendUInt16(&data, 4)
        appendUInt16(&data, length)
        appendUInt16(&data, 0)
        appendUInt16(&data, segCount &* 2)
        appendSearchFields(&data, count: segCount, size: 2)

        for seg in segments {
            appendUInt16(&data, seg.endCode)
        }

        appendUInt16(&data, 0)

        for seg in segments {
            appendUInt16(&data, seg.startCode)
        }

        for seg in segments {
            appendUInt16(&data, seg.idDelta)
        }

        for _ in segments {
            appendUInt16(&data, 0)
        }

        return data
    }

    private func buildLocaTable(offsets: [UInt32], useShort: Bool) throws(SubsetError) -> [Byte] {
        var data = [Byte]()

        if useShort {
            for offset in offsets {
                appendUInt16(&data, try fitted(offset / 2, "The size of the glyf table"))
            }
        } else {
            for offset in offsets {
                appendUInt32(&data, offset)
            }
        }

        return data
    }

    private func buildPostTable() throws(SubsetError) -> [Byte] {
        var data = [Byte]()

        appendUInt32(&data, 0x0003_0000)

        let post = fontFile.post
        guard let italicAngle = Int32(exactly: (post.italicAngle * 65536).rounded(.towardZero)) else {
            throw .buildFailed("The italic angle \(post.italicAngle) does not fit its field")
        }
        appendInt32(&data, italicAngle)
        appendInt16(&data, post.underlinePosition)
        appendInt16(&data, post.underlineThickness)
        appendUInt32(&data, post.isFixedPitch ? 1 : 0)
        appendUInt32(&data, 0)
        appendUInt32(&data, 0)
        appendUInt32(&data, 0)
        appendUInt32(&data, 0)

        return data
    }

    private func buildNameTable() throws(SubsetError) -> [Byte] {
        var data = [Byte]()

        let psName = fontFile.postScriptName
        let psNameBytes = psName.utf16.flatMap { $0.bytes(endianness: .big) }

        appendUInt16(&data, 0)
        appendUInt16(&data, 1)
        appendUInt16(&data, 18)

        appendUInt16(&data, 3)
        appendUInt16(&data, 1)
        appendUInt16(&data, 0x0409)
        appendUInt16(&data, 6)
        appendUInt16(&data, try fitted(psNameBytes.count, "The size of the PostScript name"))
        appendUInt16(&data, 0)

        data.append(contentsOf: psNameBytes)

        return data
    }

    private func fitted<T: FixedWidthInteger>(_ value: some BinaryInteger, _ name: String) throws(SubsetError) -> T {
        guard let result = T(exactly: value) else {
            throw .buildFailed("\(name), \(value), does not fit its field")
        }
        return result
    }

    private func calculateChecksum(_ data: [Byte]) -> UInt32 {
        var sum: UInt32 = 0
        var i = 0
        while i < data.count {
            var value: UInt32 = 0
            for j in (0..<4) {
                value = value << 8
                if i + j < data.count {
                    value |= UInt32(data[i + j].underlying)
                }
            }
            sum = sum &+ value
            i += 4
        }
        return sum
    }

    private func appendUInt16(_ data: inout [Byte], _ value: UInt16) {
        value.bytes(into: &data, endianness: .big)
    }

    private func appendInt16(_ data: inout [Byte], _ value: Int16) {
        value.bytes(into: &data, endianness: .big)
    }

    private func appendUInt32(_ data: inout [Byte], _ value: UInt32) {
        value.bytes(into: &data, endianness: .big)
    }

    private func appendInt32(_ data: inout [Byte], _ value: Int32) {
        value.bytes(into: &data, endianness: .big)
    }

    private func appendInt64(_ data: inout [Byte], _ value: Int64) {
        value.bytes(into: &data, endianness: .big)
    }
}

extension ISO.`14496`.`22`.FontSubsetter {

    private static func codePoints(of characters: Set<Character>) -> [UInt32] {
        var result: [UInt32] = []
        result.reserveCapacity(characters.count)
        for character in characters {
            var iterator = character.utf8.makeIterator()
            var decoder = Unicode.UTF8()
            decode: while true {
                switch decoder.decode(&iterator) {
                case .scalarValue(let scalar): result.append(scalar.value)
                case .emptyInput, .error: break decode
                }
            }
        }
        return result
    }
}

extension ISO.`14496`.`22`.FontSubsetter: Swift.Equatable {}
extension ISO.`14496`.`22`.FontSubsetter: Swift.Hashable {}
