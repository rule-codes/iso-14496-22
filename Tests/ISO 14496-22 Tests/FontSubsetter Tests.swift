import Byte
import Testing

@testable import ISO_14496_22

@Suite
struct `FontSubsetter Tests` {
    typealias FontFile = ISO.`14496`.`22`.FontFile

    typealias SubsetError = ISO.`14496`.`22`.FontSubsetter.SubsetError

    typealias Parsing = `FontFile+Parsing Tests`

    typealias Outline = `ISO.14496.22.Outline Tests`

    static let box: [UInt8] = Outline.simple([Outline.triangle])

    static func font(glyphs: [[UInt8]], mapping: [UInt32: UInt16] = [:], italicAngle: Double = 0, name: String = "Test") -> FontFile {
        let base = Build.font(glyphs: glyphs)
        return FontFile(
            data: [],
            head: base.head,
            hhea: base.hhea,
            hmtx: base.hmtx,
            maxp: base.maxp,
            cmap: .init(version: 0, encodingRecords: [], unicodeMapping: mapping),
            name: .init(format: 0, nameRecords: [], strings: [.postScriptName: name]),
            post: .init(version: .init(integer: 3, fraction: 0), italicAngle: italicAngle, underlinePosition: 0, underlineThickness: 0, isFixedPitch: false),
            loca: base.loca,
            glyf: base.glyf
        )
    }

    static func subset(_ font: FontFile, glyphs: Set<UInt16> = [], characters: Set<Character> = []) throws(SubsetError) -> [Byte] {
        try ISO.`14496`.`22`.FontSubsetter(fontFile: font).subset(glyphs: glyphs, characters: characters).data
    }

    static func table(_ tag: String, in data: [Byte]) throws -> [UInt8] {
        let bytes = data.map(\.underlying)
        let entry = try #require(stride(from: 12, to: 12 + 9 * 16, by: 16).first { Array(bytes[$0..<$0 + 4]) == Build.tag(tag) })
        func field(_ offset: Int) -> Int { bytes[offset..<offset + 4].reduce(0) { $0 << 8 | Int($1) } }
        return Array(bytes[field(entry + 8)..<field(entry + 8) + field(entry + 12)])
    }
}

extension `FontSubsetter Tests` {

    @Test
    func `The fields of the font are kept, and those that count glyphs follow the subset`() throws {
        let font = try FontFile(data: Build.file(Parsing.tables + [("loca", [0, 0, 0, 0, 0].flatMap(Build.be16)), ("glyf", [])]))
        let data = try Self.subset(font, glyphs: [1])
        let subset = try FontFile(data: data)

        let head = try Self.table("head", in: data)
        let kept: [UInt8] = Array(head[..<8]) + Array(head[12...])
        let given: [UInt8] = Array(Parsing.head[..<8]) + Array(Parsing.head[12...])
        #expect(kept == given)
        let uncounted: [UInt8] = Build.be32(0) + Build.be32(0)
        let hhea: [UInt8] = Array(Parsing.hhea[..<24]) + uncounted + Array(Parsing.hhea[32...])
        #expect(try Self.table("hhea", in: data) == hhea)
        let count: [UInt8] = Build.be32(0x0001_0000) + Build.be16(2)
        let maxp: [UInt8] = count + Array(Parsing.maxp[6...])
        #expect(try Self.table("maxp", in: data) == maxp)
        #expect(try Self.table("post", in: data) == Array(Parsing.post[..<16]) + [UInt8](repeating: 0, count: 16))
        #expect(try Self.table("name", in: data) == Parsing.name([[3, 1, 0x0409, 6, 4, 0]], strings: Build.tag("\0F\0o")))
        #expect(try Self.table("hmtx", in: data) == [500, -1, 600, -2].flatMap(Build.be16))
        #expect(subset.numGlyphs == 2)
    }

    @Test
    func `A font without glyph limits gives two zones and no other limits`() throws {
        let data = try Self.subset(Self.font(glyphs: [Self.box]))
        #expect(try Self.table("maxp", in: data) == Build.be32(0x0001_0000) + [1, 0, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0].flatMap(Build.be16))
        #expect(try Self.table("post", in: data) == Build.be32(0x0003_0000) + [UInt8](repeating: 0, count: 28))
    }

    @Test
    func `The directory lists nine tables, aligned to four bytes, with their search fields`() throws {
        let bytes = try Self.subset(Self.font(glyphs: [Self.box])).map(\.underlying)
        #expect(Array(bytes[..<12]) == Build.be32(0x0001_0000) + [9, 128, 3, 16].flatMap(Build.be16))
        let entries = (0..<9).map { Array(bytes[(12 + $0 * 16)..<(28 + $0 * 16)]) }
        #expect(entries.map { String(decoding: $0[..<4], as: UTF8.self) } == ["head", "hhea", "maxp", "hmtx", "cmap", "loca", "glyf", "post", "name"])
        #expect(entries[0][8..<16].elementsEqual(Build.be32(156) + Build.be32(54)))
        #expect(entries[1][8..<16].elementsEqual(Build.be32(212) + Build.be32(36)))
        #expect(bytes.count % 4 == 0)
    }
}

extension `FontSubsetter Tests` {

    @Test
    func `Format 4 joins consecutive codes of consecutive glyphs and ends with the last code`() throws {
        let mapping: [UInt32: UInt16] = [0x41: 1, 0x42: 2, 0x43: 1, 0x45: 3]
        let font = Self.font(glyphs: [[], [], [], []], mapping: mapping)
        let data = try Self.subset(font, glyphs: [1, 2, 3], characters: ["A", "B", "C", "E"])
        #expect(
            try Self.table("cmap", in: data) == [0, 1, 3, 1, 0, 12].flatMap(Build.be16)
                + [4, 48, 0, 8, 8, 2, 0, 0x42, 0x43, 0x45, 0xFFFF, 0, 0x41, 0x43, 0x45, 0xFFFF, -0x40, -0x42, -0x42, 1, 0, 0, 0, 0].flatMap(Build.be16)
        )
    }

    @Test
    func `Format 12 follows format 4 when a code lies above the plane, with one group for each run`() throws {
        let mapping: [UInt32: UInt16] = [0x41: 1, 0x1F600: 1, 0x1F601: 2, 0x1F602: 2, 0x1F604: 3]
        let font = Self.font(glyphs: [[], [], [], []], mapping: mapping)
        let characters = Set(mapping.keys.compactMap { Unicode.Scalar($0).map(Character.init) })
        let data = try Self.subset(font, glyphs: [1, 2, 3], characters: characters)
        let format4 = [4, 32, 0, 4, 4, 1, 0, 0x41, 0xFFFF, 0, 0x41, 0xFFFF, -0x40, 1, 0, 0].flatMap(Build.be16)
        let groups = [(0x41, 0x41, 1), (0x1F600, 0x1F601, 1), (0x1F602, 0x1F602, 2), (0x1F604, 0x1F604, 3)]
        #expect(
            try Self.table("cmap", in: data) == [0, 2, 3, 1].flatMap(Build.be16) + Build.be32(20) + [3, 10].flatMap(Build.be16) + Build.be32(52) + format4
                + Parsing.format12(groups)
        )
        #expect(try FontFile(data: data).cmap.unicodeMapping == mapping)
    }

    @Test(arguments: [(8188, [1]), (8189, [10])] as [(Int, [UInt16])])
    func `A mapping with more segments than format 4 can hold is written in format 12 alone, never a trap`(count: Int, encodings: [UInt16]) throws {
        let codes = 0x4E00..<UInt32(0x4E00 + count)
        let mapping = Dictionary(uniqueKeysWithValues: codes.map { ($0, UInt16(1)) })
        let characters = Set(codes.compactMap { Unicode.Scalar($0).map(Character.init) })
        let data = try Self.subset(Self.font(glyphs: [[], []], mapping: mapping), glyphs: [1], characters: characters)
        let cmap = try FontFile(data: data).cmap
        #expect(cmap.unicodeMapping == mapping)
        #expect(cmap.encodingRecords.map(\.encodingID) == encodings)
    }
}

extension `FontSubsetter Tests` {

    @Test
    func `Components of components are kept, a composite that contains itself ends, and what follows the components stays`() throws {
        let instructions: [UInt8] = [0, 2, 0xB0, 0x01]
        let outer = Outline.composite([Outline.component(3, 0, 0), Outline.component(1, 5, 6)]) + instructions
        let inner = Outline.composite([Outline.component(4, flags: 0x0002, 7, 8)])
        let own = Outline.composite([Outline.component(4, 0, 0)])
        let font = Self.font(glyphs: [[], outer, Self.box, inner, own])
        let subset = try ISO.`14496`.`22`.FontSubsetter(fontFile: font).subset(glyphs: [1])
        #expect(subset.renumbering == [0: 0, 1: 1, 3: 2, 4: 3])
        let expected = [
            Outline.composite([Outline.component(2, 0, 0), Outline.component(1, 5, 6)]) + instructions,
            Outline.composite([Outline.component(3, flags: 0x0002, 7, 8)]),
            Outline.composite([Outline.component(3, 0, 0)]),
        ]
        #expect(try Self.table("glyf", in: subset.data) == expected.flatMap { $0 })
    }

    @Test
    func `A glyph of odd length is padded, and one outside the tables is empty`() throws {
        let odd = Self.box
        let even = odd + [0]
        let font = Self.font(glyphs: [odd, even])
        let data = try Self.subset(font, glyphs: [1, 9])
        let start = (odd.count + 1) / 2
        let end = start + even.count / 2
        #expect(odd.count % 2 == 1)
        #expect(try Self.table("loca", in: data) == [0, start, end, end].flatMap(Build.be16))
        #expect(try Self.table("glyf", in: data) == odd + [0] + even)
    }

    @Test(arguments: [(0x1FFFE, 0), (0x20000, 1)] as [(Int, Int16)])
    func `Offsets are halved as long as they fit`(size: Int, format: Int16) throws {
        let glyph = Self.box + [UInt8](repeating: 0, count: size - Self.box.count)
        let subset = try FontFile(data: Self.subset(Self.font(glyphs: [glyph])))
        #expect(subset.head.indexToLocFormat == format)
        #expect(subset.loca?.offsets == [0, UInt32(size)])
        #expect(subset.glyf?.data.count == size)
    }

    @Test
    func `A font without glyf outlines has no subset`() {
        #expect(throws: SubsetError.missingTables("Font missing loca/glyf tables (CFF fonts not supported)")) { try Self.subset(Build.font()) }
    }

    @Test
    func `More glyphs than a font can number are refused, never a trap`() throws {
        let font = Self.font(glyphs: [[]])
        #expect(try FontFile(data: Self.subset(font, glyphs: Set(0..<0xFFFF))).numGlyphs == 0xFFFF)
        #expect(throws: SubsetError.buildFailed("The number of glyphs, 65536, does not fit its field")) { try Self.subset(font, glyphs: Set(0...0xFFFF)) }
    }

    @Test
    func `A slant or a name that does not fit its field is refused, never a trap`() throws {
        #expect(try FontFile(data: Self.subset(Self.font(glyphs: [[]], italicAngle: -32768))).post.italicAngle == -32768)
        for angle in [32768, -32769, .infinity, .nan] as [Double] {
            #expect(throws: SubsetError.buildFailed("The italic angle \(angle) does not fit its field")) { try Self.subset(Self.font(glyphs: [[]], italicAngle: angle)) }
        }
        let longest = String(repeating: "a", count: 32767)
        #expect(try FontFile(data: Self.subset(Self.font(glyphs: [[]], name: longest))).postScriptName == longest)
        #expect(throws: SubsetError.buildFailed("The size of the PostScript name, 65536, does not fit its field")) {
            try Self.subset(Self.font(glyphs: [[]], name: longest + "a"))
        }
    }

    @Test
    func `A tag literal is padded with spaces, and a character that is not ASCII is one`() {
        #expect(ISO.`14496`.`22`.Tag("").value == 0x2020_2020)
        #expect(ISO.`14496`.`22`.Tag("abcde").description == "abcd")
        #expect(ISO.`14496`.`22`.Tag("a\u{E9}b").description == "a  b")
    }
}
