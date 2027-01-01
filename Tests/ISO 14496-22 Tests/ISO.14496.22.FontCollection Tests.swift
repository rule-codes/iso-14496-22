import Byte
import Testing

@testable import ISO_14496_22

@Suite
struct `ISO.14496.22.FontCollection Tests` {
    typealias FontCollection = ISO.`14496`.`22`.FontCollection

    typealias FontFile = ISO.`14496`.`22`.FontFile

    typealias ParsingError = FontFile.ParsingError

    typealias Parsing = `FontFile+Parsing Tests`

    static func collection(_ fonts: [[(tag: String, bytes: [UInt8])]], version: Int = 1) -> [Byte] {
        var directory = 12 + fonts.count * 4
        var table = directory + fonts.reduce(0) { $0 + 12 + $1.count * 16 }
        var offsets: [UInt8] = []
        var directories: [UInt8] = []
        var tables: [UInt8] = []
        for font in fonts {
            offsets += Build.be32(directory)
            directory += 12 + font.count * 16
            directories += Build.be32(0x0001_0000) + Build.be16(font.count) + Build.be16(0) + Build.be16(0) + Build.be16(0)
            for entry in font {
                directories += Build.tag(entry.tag) + Build.be32(0) + Build.be32(table) + Build.be32(entry.bytes.count)
                table += entry.bytes.count
                tables += entry.bytes
            }
        }
        let header = Build.tag("ttcf") + Build.be16(version) + Build.be16(0) + Build.be32(fonts.count)
        return Build.bytes(header + offsets + directories + tables)
    }

    static func tables(family: String, glyph: [UInt8]) -> [(tag: String, bytes: [UInt8])] {
        let name = Parsing.name([[3, 1, 0x0409, 1, family.utf16.count * 2, 0]], strings: family.utf16.flatMap { Build.be16(Int($0)) })
        let loca = [0, 0, glyph.count / 2, glyph.count / 2, glyph.count / 2].flatMap(Build.be16)
        return Parsing.tables.filter { $0.tag != "name" } + [("name", name), ("loca", loca), ("glyf", glyph)]
    }
}

extension `ISO.14496.22.FontCollection Tests` {

    @Test(arguments: [1, 2])
    func `Each font of a collection is opened with its own tables`(version: Int) throws {
        let first = `FontSubsetter Tests`.box + [0]
        let second = first + first
        let data = Self.collection([Self.tables(family: "One", glyph: first), Self.tables(family: "Two", glyph: second)], version: version)
        let fonts = try FontCollection(data: data).fonts.map { member throws(ParsingError) in try FontFile(member) }
        #expect(fonts.map(\.name.fontFamily) == ["One", "Two"])
        #expect(fonts.map(\.glyf?.data) == [Build.bytes(first), Build.bytes(second)])
    }

    @Test
    func `A font of a collection is subset to a file with that font alone`() throws {
        let box = `FontSubsetter Tests`.box + [0]
        let data = Self.collection([Self.tables(family: "One", glyph: []), Self.tables(family: "Two", glyph: box)])
        let font = try FontFile(try #require(FontCollection(data: data).fonts.last))
        let subset = try FontFile(data: ISO.`14496`.`22`.FontSubsetter(fontFile: font).subset(glyphs: [1]).data)
        #expect(subset.numGlyphs == 2)
        #expect(subset.glyf?.data == Build.bytes(box))
    }

    @Test
    func `A collection is not opened as a single font, nor a single font as a collection`() {
        let data = Self.collection([Parsing.tables])
        #expect(throws: ParsingError.invalidData("Invalid sfnt version: 1953784678")) { try FontFile(data: data) }
        #expect(throws: ParsingError.invalidData("Not a font collection")) { try FontCollection(data: Build.file(Parsing.tables)) }
    }

    @Test
    func `A header of an unknown version, or cut short at any byte, is refused, never a trap`() {
        #expect(throws: ParsingError.unsupportedFormat("font collection version 3")) {
            try FontCollection(data: Self.collection([Parsing.tables], version: 3))
        }
        let header = Self.collection([[]])
        for length in 0..<16 {
            #expect(throws: ParsingError.invalidData("Font collection header extends beyond file")) {
                try FontCollection(data: Array(header.prefix(length)))
            }
        }
        #expect(throws: ParsingError.invalidData("Font collection header extends beyond file")) {
            try FontCollection(data: Build.bytes(Build.tag("ttcf") + Build.be16(1) + Build.be16(0) + Build.be32(-1)))
        }
    }

    @Test
    func `A font whose directory lies past the file is refused`() throws {
        let data = Build.bytes(Build.tag("ttcf") + Build.be16(1) + Build.be16(0) + Build.be32(1) + Build.be32(-1))
        let member = try #require(FontCollection(data: data).fonts.first)
        #expect(throws: ParsingError.invalidData("File too small for offset table")) { try FontFile(member) }
    }
}
