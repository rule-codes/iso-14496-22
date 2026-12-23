import Byte
import Testing

@testable import ISO_14496_22

@Suite
struct `Parsing Tests` {

    @Test
    func `Rejects empty data`() {
        #expect(throws: ISO.`14496`.`22`.FontFile.ParsingError.self) {
            _ = try ISO.`14496`.`22`.FontFile(data: [Byte]())
        }
    }

    @Test
    func `Parsing errors are equal when case and message are`() {
        typealias Failure = ISO.`14496`.`22`.FontFile.ParsingError
        #expect(Failure.missingTable("head") == .missingTable("head"))
        #expect(Failure.missingTable("head") != .missingTable("hhea"))
        #expect(Failure.missingTable("head") != .invalidData("head"))
        #expect(Set([Failure.invalidData("a"), .invalidData("a"), .unsupportedFormat("a")]).count == 2)
    }

    @Test
    func `Rejects data too small for header`() {
        let smallData = [0, 1, 0, 0].map(Byte.init(bitPattern:))
        #expect(throws: ISO.`14496`.`22`.FontFile.ParsingError.self) {
            _ = try ISO.`14496`.`22`.FontFile(data: smallData)
        }
    }

    @Test
    func `Rejects invalid sfnt version`() {

        let invalidData = [0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0, 0, 0, 0, 0, 0].map(Byte.init(bitPattern:))
        #expect(throws: ISO.`14496`.`22`.FontFile.ParsingError.self) {
            _ = try ISO.`14496`.`22`.FontFile(data: invalidData)
        }
    }
}

@Suite
struct `Name Tests` {

    @Test
    func `Decodes Macintosh name records as Mac Roman`() throws {
        let string: [UInt8] = [0x43, 0x61, 0x66, 0x8E, 0x20, 0xA5, 0x20, 0xDB]
        let header: [UInt8] = [0x00, 0x00, 0x00, 0x01, 0x00, 0x12]
        let record: [UInt8] = [0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x04, 0x00, UInt8(string.count), 0x00, 0x00]
        let data = (header + record + string).map(Byte.init(bitPattern:))

        let name = try ISO.`14496`.`22`.FontFile.parseName(
            data: data,
            tableOffsets: ["name": (offset: 0, length: UInt32(data.count))]
        )

        #expect(name.strings[.fullFontName] == "Caf\u{E9} \u{2022} \u{20AC}")
    }
}

@Suite
struct `Head Tests` {

    @Test
    func `Default initialization`() {
        let head = ISO.`14496`.`22`.HeadTable()
        #expect(head.majorVersion == 1)
        #expect(head.minorVersion == 0)
        #expect(head.unitsPerEm == 1000)
        #expect(head.magicNumber == 0x5F0F_3CF5)
    }

    @Test
    func `Options option set`() {
        let flags: ISO.`14496`.`22`.HeadTable.Options = [.baselineAtY0, .leftSidebearingAtX0]
        #expect(flags.contains(.baselineAtY0))
        #expect(flags.contains(.leftSidebearingAtX0))
        #expect(!flags.contains(.instructionsDependOnPointSize))
    }
}

@Suite
struct `Hmtx Tests` {

    @Test
    func `Advance width lookup`() {
        let metrics = [
            ISO.`14496`.`22`.LongHorMetric(advanceWidth: 500, leftSideBearing: 50),
            ISO.`14496`.`22`.LongHorMetric(advanceWidth: 600, leftSideBearing: 60),
            ISO.`14496`.`22`.LongHorMetric(advanceWidth: 700, leftSideBearing: 70),
        ]
        let table = ISO.`14496`.`22`.HmtxTable(
            hMetrics: metrics,
            leftSideBearings: [80, 90],
            numberOfHMetrics: 3
        )

        #expect(table.advanceWidth(for: 0) == 500)
        #expect(table.advanceWidth(for: 1) == 600)
        #expect(table.advanceWidth(for: 2) == 700)

        #expect(table.advanceWidth(for: 3) == 700)
        #expect(table.advanceWidth(for: 4) == 700)
    }

    @Test
    func `Left side bearing lookup`() {
        let metrics = [
            ISO.`14496`.`22`.LongHorMetric(advanceWidth: 500, leftSideBearing: 50),
            ISO.`14496`.`22`.LongHorMetric(advanceWidth: 600, leftSideBearing: 60),
        ]
        let table = ISO.`14496`.`22`.HmtxTable(
            hMetrics: metrics,
            leftSideBearings: [80, 90],
            numberOfHMetrics: 2
        )

        #expect(table.leftSideBearing(for: 0) == 50)
        #expect(table.leftSideBearing(for: 1) == 60)
        #expect(table.leftSideBearing(for: 2) == 80)
        #expect(table.leftSideBearing(for: 3) == 90)
    }
}

@Suite
struct `Cmap Tests` {

    @Test
    func `Glyph index lookup`() {
        let mapping: [UInt32: UInt16] = [
            65: 1,
            66: 2,
            67: 3,
        ]
        let table = ISO.`14496`.`22`.CmapTable(
            version: 0,
            encodingRecords: [],
            unicodeMapping: mapping
        )

        #expect(table.glyphIndex(for: 65) == 1)
        #expect(table.glyphIndex(for: 66) == 2)
        #expect(table.glyphIndex(for: 67) == 3)
        #expect(table.glyphIndex(for: 68) == nil)
    }

    private func cmap(platformID: UInt8, encodingID: UInt8, subtable: [UInt8]) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> ISO.`14496`.`22`.CmapTable {
        let header: [UInt8] = [0x00, 0x00, 0x00, 0x01, 0x00, platformID, 0x00, encodingID, 0x00, 0x00, 0x00, 0x0C]
        let data = (header + subtable).map(Byte.init(bitPattern:))
        return try ISO.`14496`.`22`.FontFile.parseCmap(
            data: data,
            tableOffsets: ["cmap": (offset: 0, length: UInt32(data.count))]
        )
    }

    @Test
    func `Rejects an unsupported cmap format`() {
        let subtable: [UInt8] = [0x00, 0x02, 0x00, 0x06, 0x00, 0x00]
        do throws(ISO.`14496`.`22`.FontFile.ParsingError) {
            let table = try cmap(platformID: 3, encodingID: 1, subtable: subtable)
            Issue.record("Parsed an unsupported format as \(table.unicodeMapping)")
        } catch {
            guard case .unsupportedFormat = error else {
                Issue.record("Unexpected error \(error)")
                return
            }
        }
    }

    @Test
    func `Parses a format 6 cmap`() throws {
        let subtable: [UInt8] = [0x00, 0x06, 0x00, 0x10, 0x00, 0x00, 0x00, 0x41, 0x00, 0x03, 0x00, 0x05, 0x00, 0x00, 0x00, 0x07]
        let table = try cmap(platformID: 0, encodingID: 3, subtable: subtable)
        #expect(table.unicodeMapping == [0x41: 5, 0x43: 7])
    }

    @Test
    func `Parses a format 0 cmap`() throws {
        let subtable: [UInt8] = [0x00, 0x00, 0x01, 0x06, 0x00, 0x00] + (0..<256).map { $0 == 0x41 ? 9 : 0 }
        let table = try cmap(platformID: 3, encodingID: 1, subtable: subtable)
        #expect(table.unicodeMapping == [0x41: 9])
    }

    @Test
    func `Ignores a variation sequence subtable as a mapping`() throws {
        let subtable: [UInt8] = [0x00, 0x0E, 0x00, 0x00, 0x00, 0x0A, 0x00, 0x00, 0x00, 0x00]
        let table = try cmap(platformID: 0, encodingID: 5, subtable: subtable)
        #expect(table.unicodeMapping.isEmpty)
    }
}

private enum Fixture {

    static let simple = [0x00, 0x01, 0x00, 0x00, 0x00, 0x00, 0x00, 0x64, 0x00, 0x64, 0x00, 0x00]
        .map(Byte.init(bitPattern:))

    static let composite = [
        0xFF, 0xFF, 0x00, 0x00, 0x00, 0x00, 0x00, 0x64, 0x00, 0x64,
        0x00, 0x22, 0x00, 0x05, 0x00, 0x00,
        0x00, 0x02, 0x00, 0x07, 0x00, 0x00,
    ].map(Byte.init(bitPattern:))

    static let glyphs = [simple, simple, simple, simple, simple, simple, composite, simple, simple]

    static let offsets = glyphs.reduce(into: [UInt32(0)]) { $0.append($0.last! + UInt32($1.count)) }

    static let mapping: [UInt32: UInt16] = [72: 1, 101: 2, 108: 3, 111: 4, 65: 5, 193: 6, 180: 7, 90: 8]

    static let font = font(mapping: mapping)

    static func font(mapping: [UInt32: UInt16]) -> ISO.`14496`.`22`.FontFile {
        ISO.`14496`.`22`.FontFile(
            data: [],
            head: ISO.`14496`.`22`.HeadTable(),
            hhea: ISO.`14496`.`22`.HheaTable(
                ascender: 800,
                descender: -200,
                lineGap: 0,
                advanceWidthMax: 580,
                numberOfHMetrics: 9
            ),
            hmtx: ISO.`14496`.`22`.HmtxTable(
                hMetrics: (0..<9).map { ISO.`14496`.`22`.LongHorMetric(advanceWidth: 500 + UInt16($0) * 10, leftSideBearing: 0) },
                leftSideBearings: [],
                numberOfHMetrics: 9
            ),
            maxp: ISO.`14496`.`22`.MaxpTable(numGlyphs: 9),
            cmap: ISO.`14496`.`22`.CmapTable(version: 0, encodingRecords: [], unicodeMapping: mapping),
            name: ISO.`14496`.`22`.NameTable(format: 0, nameRecords: [], strings: [.postScriptName: "Fixture-Regular"]),
            post: ISO.`14496`.`22`.PostTable(
                version: ISO.`14496`.`22`.Fixed(integer: 3, fraction: 0),
                italicAngle: 0,
                underlinePosition: -100,
                underlineThickness: 50,
                isFixedPitch: false
            ),
            loca: ISO.`14496`.`22`.LocaTable(offsets: offsets),
            glyf: ISO.`14496`.`22`.GlyfTable(data: glyphs.flatMap { $0 }, tableOffset: 0)
        )
    }

    static func serialized(_ characters: Set<Character>) throws(ISO.`14496`.`22`.FontSubsetter.SubsetError) -> [Byte] {
        try ISO.`14496`.`22`.FontSubsetter(fontFile: font).subset(characters: characters)
    }

    static var characters: Set<Character> {
        Set(mapping.keys.map { Character(Unicode.Scalar($0)!) })
    }
}

@Suite
struct `Serialization Tests` {

    @Test
    func `Parses a serialized font`() throws {
        let fontFile = try ISO.`14496`.`22`.FontFile(data: Fixture.serialized(Fixture.characters))

        #expect(fontFile.head.unitsPerEm == 1000)
        #expect(fontFile.head.magicNumber == 0x5F0F_3CF5)
        #expect(fontFile.maxp.numGlyphs == 9)
        #expect(fontFile.postScriptName == "Fixture-Regular")
        #expect(fontFile.cmap.unicodeMapping == Fixture.mapping)
        let glyphA = try #require(fontFile.cmap.glyphIndex(for: 65))
        #expect(fontFile.hmtx.advanceWidth(for: glyphA) == 550)
    }

    @Test
    func `Rejects a truncated serialized font`() throws {
        let truncated = try Array(Fixture.serialized(Fixture.characters).prefix(40))
        #expect(throws: ISO.`14496`.`22`.FontFile.ParsingError.self) {
            _ = try ISO.`14496`.`22`.FontFile(data: truncated)
        }
    }

    @Test
    func `Parses loca and glyf tables of a serialized font`() throws {
        let fontFile = try ISO.`14496`.`22`.FontFile(data: Fixture.serialized(Fixture.characters))

        let loca = try #require(fontFile.loca)
        let glyf = try #require(fontFile.glyf)
        #expect(loca.offsets == Fixture.offsets)
        #expect(glyf.data == Fixture.glyphs.flatMap { $0 })

        let range = try #require(loca.glyphRange(for: 5))
        #expect(glyf.glyphData(start: range.start, end: range.end) == Fixture.simple)
    }

    @Test
    func `Detects composite glyphs`() throws {
        let loca = try #require(Fixture.font.loca)
        let glyf = try #require(Fixture.font.glyf)

        let composite = (0..<Fixture.font.maxp.numGlyphs).filter { glyphIndex in
            loca.glyphRange(for: glyphIndex).map { glyf.isComposite(start: $0.start, end: $0.end) } ?? false
        }
        #expect(composite == [6])

        let range = try #require(loca.glyphRange(for: 6))
        #expect(glyf.componentGlyphIDs(start: range.start, end: range.end) == [5, 7])
    }
}

@Suite
struct `Subsetter Tests` {

    @Test
    func `Subsets the fixture to ASCII only`() throws {
        let asciiChars = Set((32...126).map { Character(UnicodeScalar($0)!) })
        let subsetData = try Fixture.serialized(asciiChars)

        #expect(try subsetData.count < Fixture.serialized(Fixture.characters).count)

        let subsetFont = try ISO.`14496`.`22`.FontFile(data: subsetData)
        #expect(subsetFont.head.magicNumber == 0x5F0F_3CF5)
        #expect(subsetFont.maxp.numGlyphs == 7)
        #expect(subsetFont.cmap.glyphIndex(for: 65) != nil)
        #expect(subsetFont.cmap.glyphIndex(for: 193) == nil)
    }

    @Test
    func `Subsets to minimal character set`() throws {
        let subsetFont = try ISO.`14496`.`22`.FontFile(data: Fixture.serialized(["H", "e", "l", "o"]))

        #expect(subsetFont.maxp.numGlyphs == 5)
        #expect(subsetFont.cmap.glyphIndex(for: UInt32(Character("H").asciiValue!)) != nil)
        #expect(subsetFont.cmap.glyphIndex(for: UInt32(Character("e").asciiValue!)) != nil)
        #expect(subsetFont.cmap.glyphIndex(for: UInt32(Character("l").asciiValue!)) != nil)
        #expect(subsetFont.cmap.glyphIndex(for: UInt32(Character("o").asciiValue!)) != nil)
    }

    @Test
    func `Subsets by glyph and reports the renumbering`() throws {
        let subset = try ISO.`14496`.`22`.FontSubsetter(fontFile: Fixture.font).subset(glyphs: [6])

        #expect(subset.renumbering == [0: 0, 5: 1, 6: 2, 7: 3])
        let subsetFont = try ISO.`14496`.`22`.FontFile(data: subset.data)
        #expect(subsetFont.maxp.numGlyphs == 4)
        #expect(subsetFont.hmtx.advanceWidth(for: 1) == Fixture.font.hmtx.advanceWidth(for: 5))
    }

    @Test
    func `Subset font checksum adjustment balances the whole font`() throws {
        let subsetData = try Fixture.serialized(Fixture.characters)
        let subsetFont = try ISO.`14496`.`22`.FontFile(data: subsetData)

        let padded = subsetData + Array(repeating: Byte(bitPattern: 0), count: (4 - subsetData.count % 4) % 4)
        let sum = stride(from: 0, to: padded.count, by: 4).reduce(UInt32(0)) { sum, index in
            sum &+ padded[index..<index + 4].reduce(UInt32(0)) { $0 << 8 | UInt32($1.underlying) }
        }

        #expect(subsetFont.head.checksumAdjustment != 0)
        #expect(sum == 0xB1B0_AFBA)
    }

    @Test
    func `Subsetting keeps a run of consecutive code points mapped to consecutive glyphs`() throws {
        let mapping: [UInt32: UInt16] = [65: 1, 66: 2, 67: 3]
        let font = Fixture.font(mapping: mapping)
        let subsetFont = try ISO.`14496`.`22`.FontFile(
            data: ISO.`14496`.`22`.FontSubsetter(fontFile: font).subset(characters: ["A", "B", "C"])
        )

        #expect(subsetFont.cmap.unicodeMapping == mapping)
    }

    @Test
    func `Subsetting keeps mappings above the BMP`() throws {
        let mapping: [UInt32: UInt16] = [65: 5, 0x1F600: 2, 0x1F601: 3, 0x1F680: 8]
        let font = Fixture.font(mapping: mapping)
        let characters: Set<Character> = ["A", "\u{1F600}", "\u{1F601}", "\u{1F680}"]
        let subsetFont = try ISO.`14496`.`22`.FontFile(
            data: ISO.`14496`.`22`.FontSubsetter(fontFile: font).subset(characters: characters)
        )

        #expect(subsetFont.maxp.numGlyphs == 5)
        #expect(subsetFont.cmap.unicodeMapping == [65: 3, 0x1F600: 1, 0x1F601: 2, 0x1F680: 4])
        #expect(subsetFont.cmap.encodingRecords.map(\.encodingID) == [1, 10])
    }

    @Test
    func `Subsetting keeps and renumbers composite components`() throws {
        let subsetFont = try ISO.`14496`.`22`.FontFile(data: Fixture.serialized(["\u{C1}"]))

        #expect(subsetFont.maxp.numGlyphs == 4)
        let loca = try #require(subsetFont.loca)
        let glyf = try #require(subsetFont.glyf)
        let glyph = try #require(subsetFont.cmap.glyphIndex(for: 193))
        let range = try #require(loca.glyphRange(for: glyph))
        #expect(glyf.componentGlyphIDs(start: range.start, end: range.end) == [1, 3])
    }
}

@Suite
struct `Directory Tests` {

    private static func font(
        platformID: Int = 3,
        adding tables: [(tag: String, bytes: [UInt8])] = []
    ) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> ISO.`14496`.`22`.FontFile {
        let zeros = { (count: Int) in [UInt8](repeating: 0, count: count) }
        let hhea = Build.be32(0x0001_0000) + Build.be16(750) + Build.be16(-250) + Build.be16(90) + zeros(24) + Build.be16(2)
        let hmtx = Build.be16(500) + Build.be16(0) + Build.be16(600) + Build.be16(0)
        let subtable = Build.be16(6) + Build.be16(12) + Build.be16(0) + Build.be16(0x41) + Build.be16(1) + Build.be16(1)
        let cmap = Build.be16(0) + Build.be16(1) + Build.be16(platformID) + Build.be16(1) + Build.be32(12) + subtable
        let record = Build.be16(platformID) + Build.be16(1) + Build.be16(0x0409) + Build.be16(1) + Build.be16(0) + Build.be16(0)
        return try ISO.`14496`.`22`.FontFile(
            data: Build.file(
                [
                    ("head", zeros(54)),
                    ("hhea", hhea),
                    ("maxp", Build.be32(0x0000_5000) + Build.be16(2)),
                    ("hmtx", hmtx),
                    ("cmap", cmap),
                    ("name", Build.be16(0) + Build.be16(1) + Build.be16(18) + record),
                    ("post", zeros(32)),
                ] + tables
            )
        )
    }

    @Test
    func `Reads the vertical metrics from hhea`() throws {
        let font = try Self.font()

        #expect(font.ascender == 750)
        #expect(font.descender == -250)
        #expect(font.lineGap == 90)
    }

    @Test
    func `Gives an unmapped code point the advance of the missing glyph`() throws {
        let font = try Self.font()

        #expect(font.advanceWidth(for: UInt32(0x41)) == 600)
        #expect(font.advanceWidth(for: UInt32(0x42)) == 500)
    }

    @Test
    func `Records an unknown platform as custom`() throws {
        let font = try Self.font(platformID: 9)

        #expect(font.cmap.encodingRecords.map(\.platformID) == [.custom])
        #expect(font.name.nameRecords.map(\.platformID) == [.custom])
    }

    @Test
    func `Keeps the CFF2, kern and GPOS tables as they are`() throws {
        let font = try Self.font(adding: [("CFF2", [2, 0]), ("kern", [0, 0]), ("GPOS", [0, 1])])

        #expect(font.cff?.data == Build.bytes([2, 0]))
        #expect(font.kern?.data == Build.bytes([0, 0]))
        #expect(font.gpos?.data == Build.bytes([0, 1]))
    }
}

@Suite
struct `Fixed Tests` {

    @Test
    func `Integer value`() {
        let fixed = ISO.`14496`.`22`.Fixed(integer: 12, fraction: 0)
        #expect(fixed.doubleValue == 12.0)
    }

    @Test
    func `Fractional value`() {

        let fixed = ISO.`14496`.`22`.Fixed(integer: 0, fraction: 32768)
        #expect(fixed.doubleValue == 0.5)
    }

    @Test
    func `Raw value initialization`() {

        let fixed = ISO.`14496`.`22`.Fixed(rawValue: 0x0001_0000)
        #expect(fixed.integer == 1)
        #expect(fixed.fraction == 0)
        #expect(fixed.doubleValue == 1.0)
    }
}
