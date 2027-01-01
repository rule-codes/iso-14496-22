public import Byte

extension ISO.`14496`.`22`.FontFile {

    public init(data: [Byte]) throws(ParsingError) {
        try self.init(data: data, directory: 0)
    }

    public init(_ member: ISO.`14496`.`22`.FontCollection.Member) throws(ParsingError) {
        try self.init(data: member.data, directory: member.directory)
    }

    private init(data: [Byte], directory: Int) throws(ParsingError) {
        self.data = data

        let bytes = ISO.`14496`.`22`.Bytes(data).from(directory)
        guard bytes.count >= 12 else {
            throw ParsingError.invalidData("File too small for offset table")
        }

        let small = ParsingError.invalidData("Table directory extends beyond file")
        let sfntVersion: UInt32 = try bytes.integer(at: 0, or: small)

        let knownVersions: Set<UInt32> = [0x0001_0000, 0x4F54_544F, 0x7472_7565, 0x7479_7031]
        guard knownVersions.contains(sfntVersion) else {
            throw ParsingError.invalidData("Invalid sfnt version: \(sfntVersion)")
        }

        var tableOffsets: [String: (offset: UInt32, length: UInt32)] = [:]
        let numTables = try bytes.u16(4, or: small)
        for index in 0..<numTables {
            guard let entry = bytes.part(at: 12 + index * 16, count: 16) else { throw small }
            let tag = String(decoding: entry.storage.prefix(4), as: UTF8.self)
            tableOffsets[tag] = (try entry.integer(at: 8, or: small), try entry.integer(at: 12, or: small))
        }

        self.head = try Self.parseHead(data: data, tableOffsets: tableOffsets)
        self.hhea = try Self.parseHhea(data: data, tableOffsets: tableOffsets)
        self.maxp = try Self.parseMaxp(data: data, tableOffsets: tableOffsets)
        self.hmtx = try Self.parseHmtx(
            data: data,
            tableOffsets: tableOffsets,
            numberOfHMetrics: hhea.numberOfHMetrics,
            numGlyphs: maxp.numGlyphs
        )
        self.cmap = try Self.parseCmap(data: data, tableOffsets: tableOffsets)
        self.name = try Self.parseName(data: data, tableOffsets: tableOffsets)
        self.post = try Self.parsePost(data: data, tableOffsets: tableOffsets)
        self.os2 = try Self.parseOS2(data: data, tableOffsets: tableOffsets)

        self.loca = Self.parseLoca(
            data: data,
            tableOffsets: tableOffsets,
            indexToLocFormat: head.indexToLocFormat,
            numGlyphs: maxp.numGlyphs
        )
        self.glyf = Self.parseGlyf(data: data, tableOffsets: tableOffsets)
        self.cff = (Self.table("CFF ", data: data, tableOffsets: tableOffsets) ?? Self.table("CFF2", data: data, tableOffsets: tableOffsets))
            .map(ISO.`14496`.`22`.CFF.init(data:))
        self.kern = Self.table("kern", data: data, tableOffsets: tableOffsets).map(ISO.`14496`.`22`.Kern.init(data:))
        self.gpos = Self.table("GPOS", data: data, tableOffsets: tableOffsets).map(ISO.`14496`.`22`.GPOS.init(data:))
    }

    public enum ParsingError: Swift::Error, Hashable {
        case invalidData(String)
        case missingTable(String)
        case unsupportedFormat(String)
    }
}

extension ISO.`14496`.`22`.FontFile {
    static func parseHead(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) throws(ParsingError) -> ISO.`14496`.`22`.HeadTable {
        guard let table = tableOffsets["head"] else {
            throw ParsingError.missingTable("head")
        }
        let bytes = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("head table too small")

        return ISO.`14496`.`22`.HeadTable(
            majorVersion: try bytes.integer(at: 0, or: small),
            minorVersion: try bytes.integer(at: 2, or: small),
            fontRevision: ISO.`14496`.`22`.Fixed(rawValue: try bytes.integer(at: 4, or: small)),
            checksumAdjustment: try bytes.integer(at: 8, or: small),
            magicNumber: try bytes.integer(at: 12, or: small),
            unitsPerEm: try bytes.integer(at: 18, or: small),
            created: try bytes.integer(at: 20, or: small),
            modified: try bytes.integer(at: 28, or: small),
            xMin: try bytes.integer(at: 36, or: small),
            yMin: try bytes.integer(at: 38, or: small),
            xMax: try bytes.integer(at: 40, or: small),
            yMax: try bytes.integer(at: 42, or: small),
            macStyle: ISO.`14496`.`22`.HeadTable.MacStyle(rawValue: try bytes.integer(at: 44, or: small)),
            lowestRecPPEM: try bytes.integer(at: 46, or: small),
            fontDirectionHint: try bytes.integer(at: 48, or: small),
            indexToLocFormat: try bytes.integer(at: 50, or: small),
            glyphDataFormat: try bytes.integer(at: 52, or: small),
            flags: ISO.`14496`.`22`.HeadTable.Options(rawValue: try bytes.integer(at: 16, or: small))
        )
    }

    static func parseHhea(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) throws(ParsingError) -> ISO.`14496`.`22`.HheaTable {
        guard let table = tableOffsets["hhea"] else {
            throw ParsingError.missingTable("hhea")
        }
        let bytes = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("hhea table too small")

        return ISO.`14496`.`22`.HheaTable(
            majorVersion: try bytes.integer(at: 0, or: small),
            minorVersion: try bytes.integer(at: 2, or: small),
            ascender: try bytes.integer(at: 4, or: small),
            descender: try bytes.integer(at: 6, or: small),
            lineGap: try bytes.integer(at: 8, or: small),
            advanceWidthMax: try bytes.integer(at: 10, or: small),
            minLeftSideBearing: try bytes.integer(at: 12, or: small),
            minRightSideBearing: try bytes.integer(at: 14, or: small),
            xMaxExtent: try bytes.integer(at: 16, or: small),
            caretSlopeRise: try bytes.integer(at: 18, or: small),
            caretSlopeRun: try bytes.integer(at: 20, or: small),
            caretOffset: try bytes.integer(at: 22, or: small),
            reserved1: try bytes.integer(at: 24, or: small),
            reserved2: try bytes.integer(at: 26, or: small),
            reserved3: try bytes.integer(at: 28, or: small),
            reserved4: try bytes.integer(at: 30, or: small),
            metricDataFormat: try bytes.integer(at: 32, or: small),
            numberOfHMetrics: try bytes.integer(at: 34, or: small)
        )
    }

    static func parseMaxp(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) throws(ParsingError) -> ISO.`14496`.`22`.MaxpTable {
        guard let table = tableOffsets["maxp"] else {
            throw ParsingError.missingTable("maxp")
        }
        let bytes = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("maxp table too small")

        let version: UInt32 = try bytes.integer(at: 0, or: small)
        let numGlyphs: UInt16 = try bytes.integer(at: 4, or: small)

        guard version == 0x0001_0000 && bytes.count >= 32 else {
            return ISO.`14496`.`22`.MaxpTable(numGlyphs: numGlyphs)
        }

        return ISO.`14496`.`22`.MaxpTable(
            numGlyphs: numGlyphs,
            maxPoints: try bytes.integer(at: 6, or: small),
            maxContours: try bytes.integer(at: 8, or: small),
            maxCompositePoints: try bytes.integer(at: 10, or: small),
            maxCompositeContours: try bytes.integer(at: 12, or: small),
            maxZones: try bytes.integer(at: 14, or: small),
            maxTwilightPoints: try bytes.integer(at: 16, or: small),
            maxStorage: try bytes.integer(at: 18, or: small),
            maxFunctionDefs: try bytes.integer(at: 20, or: small),
            maxInstructionDefs: try bytes.integer(at: 22, or: small),
            maxStackElements: try bytes.integer(at: 24, or: small),
            maxSizeOfInstructions: try bytes.integer(at: 26, or: small),
            maxComponentElements: try bytes.integer(at: 28, or: small),
            maxComponentDepth: try bytes.integer(at: 30, or: small)
        )
    }

    static func parseHmtx(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)],
        numberOfHMetrics: UInt16,
        numGlyphs: UInt16
    ) throws(ParsingError) -> ISO.`14496`.`22`.HmtxTable {
        guard let table = tableOffsets["hmtx"] else {
            throw ParsingError.missingTable("hmtx")
        }
        var rest = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("hmtx table too small")
        let bearings = max(Int(numGlyphs) - Int(numberOfHMetrics), 0)

        var hMetrics: [ISO.`14496`.`22`.LongHorMetric] = []
        hMetrics.reserveCapacity(Int(numberOfHMetrics))
        for _ in 0..<numberOfHMetrics {
            hMetrics.append(
                ISO.`14496`.`22`.LongHorMetric(advanceWidth: try rest.next(or: small), leftSideBearing: try rest.next(or: small))
            )
        }

        var leftSideBearings: [Int16] = []
        leftSideBearings.reserveCapacity(bearings)
        for _ in 0..<bearings {
            leftSideBearings.append(try rest.next(or: small))
        }

        return ISO.`14496`.`22`.HmtxTable(
            hMetrics: hMetrics,
            leftSideBearings: leftSideBearings,
            numberOfHMetrics: numberOfHMetrics
        )
    }

    static func parseCmap(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) throws(ParsingError) -> ISO.`14496`.`22`.CmapTable {
        guard let table = tableOffsets["cmap"] else {
            throw ParsingError.missingTable("cmap")
        }
        let bytes = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("cmap table too small")

        let version: UInt16 = try bytes.integer(at: 0, or: small)
        let numTables = try bytes.u16(2, or: small)

        var encodingRecords: [ISO.`14496`.`22`.EncodingRecord] = []
        encodingRecords.reserveCapacity(numTables)

        var bestSubtableOffset: UInt32?
        var bestPriority = -1
        var isBestDeprecated = false

        for index in 0..<numTables {
            guard let entry = bytes.part(at: 4 + index * 8, count: 8) else { break }
            let platformID: UInt16 = try entry.integer(at: 0, or: small)
            let encodingID: UInt16 = try entry.integer(at: 2, or: small)
            let subtableOffset: UInt32 = try entry.integer(at: 4, or: small)

            let record = ISO.`14496`.`22`.EncodingRecord(
                platformID: ISO.`14496`.`22`.PlatformID(rawValue: platformID) ?? .custom,
                encodingID: encodingID,
                subtableOffset: subtableOffset
            )
            encodingRecords.append(record)

            let priority: Int
            priority =
                if platformID == 3 && encodingID == 10 {
                    4
                } else if platformID == 3 && encodingID == 1 {
                    3
                } else if platformID == 0 && encodingID == 4 {
                    2
                } else if platformID == 0 && encodingID == 3 {
                    1
                } else if platformID == 0 && encodingID != 5 {
                    0
                } else {
                    -1
                }

            if priority > bestPriority {
                bestPriority = priority
                bestSubtableOffset = subtableOffset
                isBestDeprecated = platformID == 0 && encodingID <= 2
            }
        }

        var unicodeMapping: [UInt32: UInt16] = [:]

        if let subtableOffset = bestSubtableOffset {
            do throws(ParsingError) {
                unicodeMapping = try parseSubtable(bytes.from(Int(subtableOffset)))
            } catch {
                guard isBestDeprecated else { throw error }
            }
        }

        return ISO.`14496`.`22`.CmapTable(
            version: version,
            encodingRecords: encodingRecords,
            unicodeMapping: unicodeMapping
        )
    }

    private static func parseSubtable(_ subtable: ISO.`14496`.`22`.Bytes) throws(ParsingError) -> [UInt32: UInt16] {
        let format = try subtable.u16(0, or: ParsingError.invalidData("cmap subtable extends beyond file"))
        return switch format {
        case 0: try parseFormat0(subtable)
        case 4: try parseFormat4(subtable)
        case 6: try parseFormat6(subtable)
        case 12: try parseFormat12(subtable)
        default: throw ParsingError.unsupportedFormat("cmap format \(format)")
        }
    }

    private static func parseFormat0(_ subtable: ISO.`14496`.`22`.Bytes) throws(ParsingError) -> [UInt32: UInt16] {
        guard let glyphs = subtable.part(at: 6, count: 256) else {
            throw ParsingError.invalidData("cmap format 0 extends beyond table")
        }

        var mapping: [UInt32: UInt16] = [:]
        for (code, glyph) in zip(UInt32(0)..<256, glyphs.storage) where glyph.underlying != 0 {
            mapping[code] = UInt16(glyph.underlying)
        }
        return mapping
    }

    private static func parseFormat6(_ subtable: ISO.`14496`.`22`.Bytes) throws(ParsingError) -> [UInt32: UInt16] {
        let header = ParsingError.invalidData("cmap format 6 header too small")
        let short = ParsingError.invalidData("cmap format 6 extends beyond table")
        let firstCode: UInt16 = try subtable.integer(at: 6, or: header)
        let entryCount: UInt16 = try subtable.integer(at: 8, or: header)
        guard Int(firstCode) + Int(entryCount) <= 0x10000 else { throw short }

        var mapping: [UInt32: UInt16] = [:]
        for index in 0..<entryCount {
            let glyphIndex: UInt16 = try subtable.integer(at: 10 + Int(index) * 2, or: short)
            if glyphIndex != 0 {
                mapping[UInt32(firstCode) + UInt32(index)] = glyphIndex
            }
        }
        return mapping
    }

    private static func parseFormat4(_ subtable: ISO.`14496`.`22`.Bytes) throws(ParsingError) -> [UInt32: UInt16] {
        let short = ParsingError.invalidData("cmap format 4 extends beyond table")
        let segCount = try subtable.u16(6, or: ParsingError.invalidData("cmap format 4 header too small")) / 2
        guard subtable.count >= 16 + segCount * 8 else { throw short }

        let endCodes = subtable.from(14)
        let startCodes = subtable.from(16 + segCount * 2)
        let idDeltas = subtable.from(16 + segCount * 4)
        let idRangeOffsets = subtable.from(16 + segCount * 6)

        var mapping: [UInt32: UInt16] = [:]
        for index in 0..<segCount {
            let endCode: UInt16 = try endCodes.integer(at: index * 2, or: short)
            let startCode: UInt16 = try startCodes.integer(at: index * 2, or: short)
            let idDelta: UInt16 = try idDeltas.integer(at: index * 2, or: short)
            let idRange = idRangeOffsets.from(index * 2)
            let idRangeOffset = try idRange.u16(0, or: short)

            if startCode == 0xFFFF { break }
            guard startCode <= endCode else {
                throw ParsingError.invalidData("cmap format 4 segment ends before it starts")
            }

            for code in startCode...endCode {
                let glyphIndex: UInt16
                if idRangeOffset == 0 {
                    glyphIndex = code &+ idDelta
                } else if let entry = idRange.part(at: idRangeOffset + (Int(code) - Int(startCode)) * 2, count: 2) {
                    let glyphId: UInt16 = try entry.integer(at: 0, or: short)
                    glyphIndex = glyphId != 0 ? glyphId &+ idDelta : 0
                } else {
                    glyphIndex = 0
                }
                if glyphIndex != 0 {
                    mapping[UInt32(code)] = glyphIndex
                }
            }
        }
        return mapping
    }

    private static func parseFormat12(_ subtable: ISO.`14496`.`22`.Bytes) throws(ParsingError) -> [UInt32: UInt16] {
        let numGroups = try subtable.u32(12, or: ParsingError.invalidData("cmap format 12 header too small"))
        let short = ParsingError.invalidData("cmap format 12 extends beyond table")
        guard var groups = subtable.part(at: 16, count: numGroups * 12) else { throw short }

        var mapping: [UInt32: UInt16] = [:]
        while !groups.isEmpty {
            let startCharCode: UInt32 = try groups.next(or: short)
            let endCharCode: UInt32 = try groups.next(or: short)
            let startGlyphID: UInt32 = try groups.next(or: short)
            guard startCharCode <= endCharCode, endCharCode <= 0x10FFFF else {
                throw ParsingError.invalidData("cmap format 12 group is no range of code points")
            }

            for code in startCharCode...endCharCode {
                let glyphIndex = UInt16(truncatingIfNeeded: Int(startGlyphID) + Int(code) - Int(startCharCode))
                if glyphIndex != 0 {
                    mapping[code] = glyphIndex
                }
            }
        }
        return mapping
    }

    static func parseName(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) throws(ParsingError) -> ISO.`14496`.`22`.NameTable {
        guard let table = tableOffsets["name"] else {
            throw ParsingError.missingTable("name")
        }
        let bytes = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("name table too small")

        let format: UInt16 = try bytes.integer(at: 0, or: small)
        let count = try bytes.u16(2, or: small)
        let stringData = bytes.from(try bytes.u16(4, or: small))

        var nameRecords: [ISO.`14496`.`22`.NameRecord] = []
        var strings: [ISO.`14496`.`22`.NameID: String] = [:]

        for index in 0..<count {
            guard let entry = bytes.part(at: 6 + index * 12, count: 12) else { break }
            let platformID: UInt16 = try entry.integer(at: 0, or: small)
            let encodingID: UInt16 = try entry.integer(at: 2, or: small)
            let languageID: UInt16 = try entry.integer(at: 4, or: small)
            let nameIDValue: UInt16 = try entry.integer(at: 6, or: small)
            let length: UInt16 = try entry.integer(at: 8, or: small)
            let offset: UInt16 = try entry.integer(at: 10, or: small)

            guard let nameID = ISO.`14496`.`22`.NameID(rawValue: nameIDValue) else { continue }

            let record = ISO.`14496`.`22`.NameRecord(
                platformID: ISO.`14496`.`22`.PlatformID(rawValue: platformID) ?? .custom,
                encodingID: encodingID,
                languageID: languageID,
                nameID: nameID,
                length: length,
                stringOffset: offset
            )
            nameRecords.append(record)

            let isEnglish = languageID == 0x0409 || languageID == 0
            guard isEnglish, strings[nameID] == nil, let string = stringData.part(at: Int(offset), count: Int(length)) else { continue }

            if platformID == 3 || platformID == 0 {
                var units: [UInt16] = []
                units.reserveCapacity(Int(length) / 2)
                var rest = string
                while rest.count >= 2 {
                    units.append(try rest.next(or: small))
                }
                strings[nameID] = String(decoding: units, as: UTF16.self)
            } else if platformID == 1 && encodingID == 0 {
                strings[nameID] = decodeMacRoman(string)
            }
        }

        return ISO.`14496`.`22`.NameTable(
            format: format,
            nameRecords: nameRecords,
            strings: strings
        )
    }

    static func parsePost(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) throws(ParsingError) -> ISO.`14496`.`22`.PostTable {
        guard let table = tableOffsets["post"] else {
            throw ParsingError.missingTable("post")
        }
        let bytes = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("post table too small")

        let version = ISO.`14496`.`22`.Fixed(rawValue: try bytes.integer(at: 0, or: small))
        let italicAngleFP = ISO.`14496`.`22`.Fixed(rawValue: try bytes.integer(at: 4, or: small))

        return ISO.`14496`.`22`.PostTable(
            version: version,
            italicAngle: italicAngleFP.doubleValue,
            underlinePosition: try bytes.integer(at: 8, or: small),
            underlineThickness: try bytes.integer(at: 10, or: small),
            isFixedPitch: try bytes.u32(12, or: small) != 0,
            minMemType42: try bytes.integer(at: 16, or: small),
            maxMemType42: try bytes.integer(at: 20, or: small),
            minMemType1: try bytes.integer(at: 24, or: small),
            maxMemType1: try bytes.integer(at: 28, or: small),
            glyphNames: nil
        )
    }

    static func parseOS2(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) throws(ParsingError) -> ISO.`14496`.`22`.OS2? {
        guard tableOffsets["OS/2"] != nil else {
            return nil
        }
        guard let table = table("OS/2", data: data, tableOffsets: tableOffsets) else {
            throw ParsingError.invalidData("OS/2 table extends beyond file")
        }
        return try ISO.`14496`.`22`.OS2(data: table)
    }

    static func parseLoca(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)],
        indexToLocFormat: Int16,
        numGlyphs: UInt16
    ) -> ISO.`14496`.`22`.LocaTable? {
        guard let table = tableOffsets["loca"] else {
            return nil
        }
        var rest = ISO.`14496`.`22`.Bytes(data).from(Int(table.offset))
        let small = ParsingError.invalidData("loca table too small")

        let offsets: [UInt32]
        do throws(ParsingError) {
            offsets =
                if indexToLocFormat == 0 {
                    try (0...numGlyphs).map { _ throws(ParsingError) in UInt32(try rest.next(or: small) as UInt16) * 2 }
                } else {
                    try (0...numGlyphs).map { _ throws(ParsingError) in try rest.next(or: small) }
                }
        } catch {
            return nil
        }

        return ISO.`14496`.`22`.LocaTable(offsets: offsets)
    }

    static func table(
        _ tag: String,
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) -> [Byte]? {
        guard let table = tableOffsets[tag] else { return nil }
        return ISO.`14496`.`22`.Bytes(data).part(at: Int(table.offset), count: Int(table.length)).map { Array($0.storage) }
    }

    static func parseGlyf(
        data: [Byte],
        tableOffsets: [String: (offset: UInt32, length: UInt32)]
    ) -> ISO.`14496`.`22`.GlyfTable? {
        guard let offset = tableOffsets["glyf"]?.offset, let glyphs = table("glyf", data: data, tableOffsets: tableOffsets) else { return nil }
        return ISO.`14496`.`22`.GlyfTable(data: glyphs, tableOffset: offset)
    }
}

private let macRomanHighHalf: InlineArray<128, UInt16> = [
    0x00C4, 0x00C5, 0x00C7, 0x00C9, 0x00D1, 0x00D6, 0x00DC, 0x00E1, 0x00E0, 0x00E2, 0x00E4, 0x00E3, 0x00E5, 0x00E7, 0x00E9, 0x00E8,
    0x00EA, 0x00EB, 0x00ED, 0x00EC, 0x00EE, 0x00EF, 0x00F1, 0x00F3, 0x00F2, 0x00F4, 0x00F6, 0x00F5, 0x00FA, 0x00F9, 0x00FB, 0x00FC,
    0x2020, 0x00B0, 0x00A2, 0x00A3, 0x00A7, 0x2022, 0x00B6, 0x00DF, 0x00AE, 0x00A9, 0x2122, 0x00B4, 0x00A8, 0x2260, 0x00C6, 0x00D8,
    0x221E, 0x00B1, 0x2264, 0x2265, 0x00A5, 0x00B5, 0x2202, 0x2211, 0x220F, 0x03C0, 0x222B, 0x00AA, 0x00BA, 0x03A9, 0x00E6, 0x00F8,
    0x00BF, 0x00A1, 0x00AC, 0x221A, 0x0192, 0x2248, 0x2206, 0x00AB, 0x00BB, 0x2026, 0x00A0, 0x00C0, 0x00C3, 0x00D5, 0x0152, 0x0153,
    0x2013, 0x2014, 0x201C, 0x201D, 0x2018, 0x2019, 0x00F7, 0x25CA, 0x00FF, 0x0178, 0x2044, 0x20AC, 0x2039, 0x203A, 0xFB01, 0xFB02,
    0x2021, 0x00B7, 0x201A, 0x201E, 0x2030, 0x00C2, 0x00CA, 0x00C1, 0x00CB, 0x00C8, 0x00CD, 0x00CE, 0x00CF, 0x00CC, 0x00D3, 0x00D4,
    0xF8FF, 0x00D2, 0x00DA, 0x00DB, 0x00D9, 0x0131, 0x02C6, 0x02DC, 0x00AF, 0x02D8, 0x02D9, 0x02DA, 0x00B8, 0x02DD, 0x02DB, 0x02C7,
]

private func decodeMacRoman(_ bytes: ISO.`14496`.`22`.Bytes) -> String {
    String(
        decoding: bytes.storage.map { byte in
            let value = byte.underlying
            return value < 0x80 ? UInt16(value) : macRomanHighHalf[Int(value & 0x7F)]
        },
        as: UTF16.self
    )
}
