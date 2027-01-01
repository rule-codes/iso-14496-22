import Byte
import Testing

@testable import ISO_14496_22

@Suite
struct `FontFile+Parsing Tests` {
    typealias FontFile = ISO.`14496`.`22`.FontFile

    typealias ParsingError = ISO.`14496`.`22`.FontFile.ParsingError

    static let head: [UInt8] = [
        Build.be16(1), Build.be16(2), Build.be32(0x0003_8000), Build.be32(0x0102_0304), Build.be32(0x5F0F_3CF5), Build.be16(0x0013),
        Build.be16(2048), Build.be32(1), Build.be32(2), Build.be32(-1), Build.be32(3), Build.be16(-4), Build.be16(-5), Build.be16(6), Build.be16(7),
        Build.be16(0x0041), Build.be16(8), Build.be16(-2), Build.be16(0), Build.be16(9),
    ].flatMap { $0 }

    static let hhea: [UInt8] = (1...17).flatMap { Build.be16($0 % 2 == 0 ? $0 : -$0) } + Build.be16(2)

    static let maxp: [UInt8] = Build.be32(0x0001_0000) + Build.be16(4) + (11...23).flatMap(Build.be16)

    static let hmtx: [UInt8] = [500, -1, 600, -2, -3, -4].flatMap(Build.be16)

    static let post: [UInt8] =
        Build.be32(0x0003_0000) + Build.be32(-0x000C_8000) + Build.be16(-75) + Build.be16(50) + Build.be32(1) + Build.be32(2) + Build.be32(3) + Build.be32(4) + Build.be32(5)

    static func cmap(platformID: Int = 3, encodingID: Int = 1, _ subtable: [UInt8]) -> [UInt8] {
        [0, 1, platformID, encodingID].flatMap(Build.be16) + Build.be32(12) + subtable
    }

    static let format6: [UInt8] = [6, 14, 0, 0x41, 2, 1, 2].flatMap(Build.be16)

    static func name(_ records: [[Int]], strings: [UInt8]) -> [UInt8] {
        Build.be16(0) + Build.be16(records.count) + Build.be16(6 + records.count * 12) + records.flatMap { $0.flatMap(Build.be16) } + strings
    }

    static let family = name([[3, 1, 0x0409, 1, 4, 0]], strings: Build.tag("\0F\0o"))

    static let tables: [(tag: String, bytes: [UInt8])] = [
        ("head", head), ("hhea", hhea), ("maxp", maxp), ("hmtx", hmtx), ("cmap", cmap(format6)), ("name", family), ("post", post),
    ]

    static func data(_ tag: String, _ bytes: [UInt8]?) -> [Byte] {
        let last = bytes.map { [(tag: tag, bytes: $0)] } ?? []
        return Build.file(tables.filter { $0.tag != tag } + last)
    }

    static func font(_ tag: String, _ bytes: [UInt8]) throws(ParsingError) -> FontFile {
        try FontFile(data: data(tag, bytes))
    }

    static func mapping(platformID: Int = 3, encodingID: Int = 1, _ subtable: [UInt8]) throws(ParsingError) -> [UInt32: UInt16] {
        try font("cmap", cmap(platformID: platformID, encodingID: encodingID, subtable)).cmap.unicodeMapping
    }

    static func format4(ends: [Int], starts: [Int], deltas: [Int], ranges: [Int], glyphs: [Int] = []) -> [UInt8] {
        let count = ends.count
        return ([4, 16 + count * 8 + glyphs.count * 2, 0, count * 2, 0, 0, 0] + ends + [0] + starts + deltas + ranges + glyphs).flatMap(Build.be16)
    }

    static func format12(_ groups: [(Int, Int, Int)]) -> [UInt8] {
        Build.be16(12) + Build.be16(0) + Build.be32(16 + groups.count * 12) + Build.be32(0) + Build.be32(groups.count)
            + groups.flatMap { Build.be32($0.0) + Build.be32($0.1) + Build.be32($0.2) }
    }
}

extension `FontFile+Parsing Tests` {

    @Test
    func `Every field of the head table is read from its own place`() throws {
        let head = try Self.font("head", Self.head).head
        #expect(
            head
                == ISO.`14496`.`22`.HeadTable(
                    majorVersion: 1,
                    minorVersion: 2,
                    fontRevision: .init(integer: 3, fraction: 0x8000),
                    checksumAdjustment: 0x0102_0304,
                    magicNumber: 0x5F0F_3CF5,
                    unitsPerEm: 2048,
                    created: 0x1_0000_0002,
                    modified: -0xFFFF_FFFD,
                    xMin: -4,
                    yMin: -5,
                    xMax: 6,
                    yMax: 7,
                    macStyle: [.bold, .extended],
                    lowestRecPPEM: 8,
                    fontDirectionHint: -2,
                    indexToLocFormat: 0,
                    glyphDataFormat: 9,
                    flags: [.baselineAtY0, .leftSidebearingAtX0, .instructionsMayAlterAdvanceWidth]
                )
        )
    }

    @Test
    func `Every field of the hhea, maxp and post tables is read from its own place`() throws {
        let font = try Self.font("post", Self.post)
        #expect(
            font.hhea
                == ISO.`14496`.`22`.HheaTable(
                    majorVersion: 0xFFFF,
                    minorVersion: 2,
                    ascender: -3,
                    descender: 4,
                    lineGap: -5,
                    advanceWidthMax: 6,
                    minLeftSideBearing: -7,
                    minRightSideBearing: 8,
                    xMaxExtent: -9,
                    caretSlopeRise: 10,
                    caretSlopeRun: -11,
                    caretOffset: 12,
                    reserved1: -13,
                    reserved2: 14,
                    reserved3: -15,
                    reserved4: 16,
                    metricDataFormat: -17,
                    numberOfHMetrics: 2
                )
        )
        #expect(
            font.maxp
                == ISO.`14496`.`22`.MaxpTable(
                    numGlyphs: 4,
                    maxPoints: 11,
                    maxContours: 12,
                    maxCompositePoints: 13,
                    maxCompositeContours: 14,
                    maxZones: 15,
                    maxTwilightPoints: 16,
                    maxStorage: 17,
                    maxFunctionDefs: 18,
                    maxInstructionDefs: 19,
                    maxStackElements: 20,
                    maxSizeOfInstructions: 21,
                    maxComponentElements: 22,
                    maxComponentDepth: 23
                )
        )
        #expect(
            font.post
                == ISO.`14496`.`22`.PostTable(
                    version: .init(integer: 3, fraction: 0),
                    italicAngle: -12.5,
                    underlinePosition: -75,
                    underlineThickness: 50,
                    isFixedPitch: true,
                    minMemType42: 2,
                    maxMemType42: 3,
                    minMemType1: 4,
                    maxMemType1: 5
                )
        )
    }

    @Test
    func `A maxp table of version 0_5, or one too short for version 1, gives only the number of glyphs`() throws {
        let plain = ISO.`14496`.`22`.MaxpTable(numGlyphs: 4)
        #expect(try Self.font("maxp", Build.be32(0x0000_5000) + Self.maxp.dropFirst(4)).maxp == plain)
        #expect(try Self.font("maxp", Array(Self.maxp.prefix(31))).maxp == plain)
        #expect(try Self.font("maxp", Array(Self.maxp.prefix(6))).maxp == plain)
        #expect(try Self.font("maxp", Self.maxp).maxp.maxComponentDepth == 23)
    }

    @Test
    func `Glyphs after the last full metric have a bearing of their own and the last advance`() throws {
        let font = try Self.font("hmtx", Self.hmtx)
        #expect((0..<5).map { font.advanceWidth(for: UInt16($0)) } == [500, 600, 600, 600, 600])
        #expect((0..<5).map { font.hmtx.leftSideBearing(for: $0) } == [-1, -2, -3, -4, 0])
        let empty = ISO.`14496`.`22`.HmtxTable(hMetrics: [], leftSideBearings: [], numberOfHMetrics: 0)
        #expect(empty.advanceWidth(for: 0) == 0)
        #expect(empty.leftSideBearing(for: 0) == 0)
    }

    @Test
    func `More metrics than glyphs leave no bearings`() throws {
        let font = try Self.font("maxp", Build.be32(0x0000_5000) + Build.be16(1))
        #expect(font.hmtx.hMetrics.count == 2)
        #expect(font.hmtx.leftSideBearings.isEmpty)
    }

    @Test(arguments: ["head", "hhea", "maxp", "hmtx", "cmap", "name", "post"])
    func `A font without a required table names it`(tag: String) {
        #expect(throws: ParsingError.missingTable(tag)) { try FontFile(data: Self.data(tag, nil)) }
    }

    @Test(arguments: [("head", 54), ("hhea", 36), ("maxp", 6), ("hmtx", 12), ("cmap", 4), ("name", 6), ("post", 32)])
    func `A required table is refused below its smallest size and read at it`(tag: String, size: Int) throws {
        let table = try #require(Self.tables.first { $0.tag == tag }).bytes
        for length in 0..<size {
            #expect(throws: ParsingError.invalidData("\(tag) table too small")) { try Self.font(tag, Array(table.prefix(length))) }
        }
        #expect(throws: Never.self) { try Self.font(tag, Array(table.prefix(size))) }
    }

    @Test
    func `The header and the table directory are read whole or refused`() {
        #expect(throws: ParsingError.missingTable("head")) { try FontFile(data: Build.file([])) }
        #expect(throws: ParsingError.invalidData("File too small for offset table")) { try FontFile(data: Build.file([]).dropLast()) }
        let one = Build.file([("post", [])])
        #expect(throws: ParsingError.missingTable("head")) { try FontFile(data: one) }
        #expect(throws: ParsingError.invalidData("Table directory extends beyond file")) { try FontFile(data: one.dropLast()) }
    }

    @Test
    func `Optional tables that reach past the file are left out, and OS_2 is refused`() throws {
        func cut(_ tag: String) -> [Byte] { Self.data(tag, [1, 2, 3, 4]).dropLast() }
        #expect(try FontFile(data: cut("glyf")).glyf == nil)
        #expect(try FontFile(data: cut("kern")).kern == nil)
        #expect(try Self.font("glyf", [1, 2, 3, 4]).glyf?.data == Build.bytes([1, 2, 3, 4]))
        #expect(try Self.font("kern", []).kern?.data.isEmpty == true)
        #expect(throws: ParsingError.invalidData("OS/2 table extends beyond file")) { try FontFile(data: cut("OS/2")) }
    }

    @Test
    func `The loca format says whether offsets are halved or whole, and a short table is none`() throws {
        let long = Array(Self.head.prefix(50)) + Build.be16(1) + Build.be16(0)
        func font(_ head: [UInt8], _ loca: [UInt8]) throws(ParsingError) -> FontFile {
            try FontFile(data: Build.file(Self.tables.map { $0.tag == "head" ? ("head", head) : $0 } + [("loca", loca)]))
        }
        let halved = [0, 1, 2, 3, 0xFFFF].flatMap(Build.be16)
        #expect(try font(Self.head, halved).loca?.offsets == [0, 2, 4, 6, 0x1FFFE])
        #expect(try font(Self.head, halved.dropLast()).loca == nil)
        let whole = [0, 1, 2, 3, 0x0001_0002].flatMap(Build.be32)
        #expect(try font(long, whole).loca?.offsets == [0, 1, 2, 3, 0x0001_0002])
        #expect(try font(long, whole.dropLast()).loca == nil)
    }
}

extension `FontFile+Parsing Tests` {

    @Test
    func `The best encoding is used, whatever the order of the records`() throws {
        let order = [(3, 10), (3, 1), (0, 4), (0, 3), (0, 1), (1, 0)]
        func table(_ records: [(Int, Int)]) -> [UInt8] {
            let start = 4 + records.count * 8
            return Build.be16(0) + Build.be16(records.count)
                + records.enumerated().flatMap { index, record in Build.be16(record.0) + Build.be16(record.1) + Build.be32(start + index * 12) }
                + records.flatMap { record in
                    [6, 12, 0, 0x41, 1, order.firstIndex { $0 == record }! + 1].flatMap(Build.be16)
                }
        }
        for best in 0..<5 {
            for records in [Array(order[best...]), Array(order[best...].reversed())] {
                #expect(try Self.font("cmap", table(records)).glyphIndex(for: 0x41) == UInt16(best + 1))
            }
        }
        #expect(try Self.font("cmap", table([(1, 0)])).cmap.unicodeMapping.isEmpty)
        #expect(try Self.mapping(platformID: 1, encodingID: 4, Self.format6).isEmpty)
        #expect(try Self.mapping(platformID: 1, encodingID: 3, Self.format6).isEmpty)
        #expect(try Self.mapping(platformID: 1, encodingID: 10, Self.format6).isEmpty)
        #expect(try Self.mapping(platformID: 3, encodingID: 4, Self.format6).isEmpty)
    }

    @Test
    func `Encoding and name records past the end of the file are left out`() throws {
        let cut = Build.be16(0) + Build.be16(2) + Build.be16(1) + Build.be16(0) + Build.be32(12)
        #expect(try Self.font("cmap", cut + [0, 0, 0]).cmap.encodingRecords.count == 1)
        let name = Build.be16(0) + Build.be16(2) + Build.be16(6) + [3, 1, 0x0409, 1, 0, 0].flatMap(Build.be16)
        #expect(try Self.font("name", name + [0, 0, 0]).name.nameRecords.count == 1)
    }

    @Test
    func `Format 4 maps by delta or through the glyph array`() throws {
        let table = Self.format4(
            ends: [0x42, 0x52, 0xFFFF],
            starts: [0x41, 0x50, 0xFFFF],
            deltas: [-0x40, 1, 1],
            ranges: [0, 4, 0],
            glyphs: [7, 0, 0xFFFF]
        )
        #expect(try Self.mapping(table) == [0x41: 1, 0x42: 2, 0x50: 8])
        #expect(try Self.mapping(Array(table.dropLast(2)) + Build.be16(9)) == [0x41: 1, 0x42: 2, 0x50: 8, 0x52: 10])
        #expect(try Self.mapping(Array(table.dropLast())) == [0x41: 1, 0x42: 2, 0x50: 8])
        #expect(try Self.mapping(Self.format4(ends: [0xFFFF], starts: [0xFFFE], deltas: [2], ranges: [0])) == [0xFFFF: 1])
    }

    @Test
    func `Format 12 maps ranges up to the last code point`() throws {
        let table = Self.format12([(0x41, 0x43, 0xFFFF), (0x10FFFE, 0x10FFFF, 5)])
        #expect(try Self.mapping(table) == [0x41: 0xFFFF, 0x43: 1, 0x10FFFE: 5, 0x10FFFF: 6])
        #expect(try Self.mapping(Self.format12([(5, 6, 0xFFFF_FFFF)])) == [5: 0xFFFF])
    }

    @Test
    func `A range that ends before it starts, or lies past the last code point, is invalid data, never a trap`() {
        #expect(throws: ParsingError.invalidData("cmap format 4 segment ends before it starts")) {
            try Self.mapping(Self.format4(ends: [0x41, 0xFFFF], starts: [0x42, 0xFFFF], deltas: [0, 1], ranges: [0, 0]))
        }
        for group in [(0x42, 0x41, 1), (0x41, 0x110000, 1), (0, 0xFFFF_FFFF, 0xFFFF_FFFF)] {
            #expect(throws: ParsingError.invalidData("cmap format 12 group is no range of code points")) { try Self.mapping(Self.format12([group])) }
        }
    }

    @Test
    func `Format 6 maps up to the last code of the plane and no further`() throws {
        let last = [6, 14, 0, 0xFFFE, 2, 1, 2].flatMap(Build.be16)
        #expect(try Self.mapping(last) == [0xFFFE: 1, 0xFFFF: 2])
        let past = [6, 14, 0, 0xFFFF, 2, 1, 2].flatMap(Build.be16)
        #expect(throws: ParsingError.invalidData("cmap format 6 extends beyond table")) { try Self.mapping(past) }
    }

    @Test(
        arguments: [
            ([0, 262, 0].flatMap(Build.be16) + (0..<256).map { UInt8($0) }, 0), (format6, 6),
            (format4(ends: [0x42, 0xFFFF], starts: [0x41, 0xFFFF], deltas: [-0x40, 1], ranges: [0, 0]), 4), (format12([(0x41, 0x42, 1)]), 12),
        ]
    )
    func `A mapping cut short at any byte is invalid data, never a trap`(subtable: [UInt8], format: Int) {
        #expect(throws: Never.self) { try Self.mapping(subtable) }
        for length in subtable.indices {
            #expect {
                try Self.mapping(Array(subtable.prefix(length)))
            } throws: { error in
                guard case .invalidData = error as? ParsingError else { return false }
                return true
            }
        }
    }

    @Test(arguments: [0, 1, 2])
    func `A damaged table of a deprecated Unicode encoding maps nothing`(encodingID: Int) throws {
        let damaged = Self.format4(ends: [0x41, 0xFFFF], starts: [0x42, 0xFFFF], deltas: [0, 1], ranges: [0, 0])
        #expect(try Self.mapping(platformID: 0, encodingID: encodingID, damaged).isEmpty)
        #expect(try Self.mapping(platformID: 0, encodingID: encodingID, Self.format6) == [0x41: 1, 0x42: 2])
        #expect(throws: ParsingError.invalidData("cmap format 4 segment ends before it starts")) {
            try Self.mapping(platformID: 0, encodingID: 3, damaged)
        }
    }

    @Test
    func `Names are read for English, first record first, from the encodings that are known`() throws {
        let strings: [UInt8] = Build.tag("\0A\0BCD")
        let name = try Self.font(
            "name",
            Self.name(
                [
                    [3, 1, 0x0413, 1, 4, 0], [3, 1, 0x0409, 1, 4, 0], [3, 1, 0x0409, 1, 2, 0], [0, 3, 0, 4, 2, 2], [1, 0, 0, 6, 2, 4],
                    [1, 1, 0, 2, 2, 4], [2, 0, 0, 3, 2, 4], [3, 1, 0x0409, 2, 3, 0], [3, 1, 0x0409, 5, 3, 4], [3, 1, 0x0409, 999, 2, 0],
                ],
                strings: strings
            )
        ).name
        #expect(name.strings == [.fontFamily: "AB", .fontSubfamily: "A", .fullFontName: "B", .postScriptName: "CD"])
        #expect(name.fontFamily == "AB")
        #expect(name.nameRecords.count == 9)
        #expect(try Self.font("name", Self.family).postScriptName == "Fo")
        #expect(try Self.font("name", Self.name([], strings: [])).postScriptName == "Unknown")
    }
}
