import Testing

@testable import ISO_14496_22

@Suite
struct `ISO.14496.22.CFF.Variations Tests` {
    typealias Tests = `ISO.14496.22.CFF Tests`

    static let vsindex: [UInt8] = [15]
    static let blend: [UInt8] = [16]
    static let square = [["M 10 20", "L 110 20", "L 110 120", "L 10 20", "Z"]]

    static func index(_ objects: [[UInt8]]) -> [UInt8] {
        objects.isEmpty ? Build.be32(0) : Build.be16(0) + Tests.index(objects)
    }

    static func store(regions: [[Int]], data: [[Int]]) -> [UInt8] {
        let axes = (regions.first?.count ?? 0) / 3
        let list = Build.be16(axes) + Build.be16(regions.count) + regions.joined().flatMap(Build.be16)
        let header = 8 + data.count * 4
        var offsets: [UInt8] = []
        var sets: [UInt8] = []
        for indexes in data {
            offsets += Build.be32(header + list.count + sets.count)
            sets += Build.be16(0) + Build.be16(0) + Build.be16(indexes.count) + indexes.flatMap(Build.be16)
        }
        let body = Build.be16(1) + Build.be32(header) + Build.be16(data.count) + offsets + list + sets
        return Build.be16(body.count) + body
    }

    static func table(
        _ charstrings: [[UInt8]],
        store: [UInt8] = [],
        select: [UInt8] = [],
        fonts: [(variation: Int, local: [[UInt8]])] = [(0, [])]
    ) -> [UInt8] {
        let topSize = 13 + (store.isEmpty ? 0 : 6) + (select.isEmpty ? 0 : 7)
        let storeOffset = 5 + topSize + 4
        let characters = index(charstrings)
        let charStringsOffset = storeOffset + store.count
        let selectOffset = charStringsOffset + characters.count
        let arrayOffset = selectOffset + select.count
        let arraySize = 5 + (fonts.count + 1) * 2 + fonts.count * 11
        var privates: [UInt8] = []
        var dictionaries: [[UInt8]] = []
        for font in fonts {
            dictionaries.append(Tests.operand(12) + Tests.operand(arrayOffset + arraySize + privates.count) + [18])
            privates += Tests.operand(font.variation) + [22] + Tests.operand(12) + [19] + index(font.local)
        }
        var top = Tests.operand(charStringsOffset) + [17] + Tests.operand(arrayOffset) + [12, 36]
        top += store.isEmpty ? [] : Tests.operand(storeOffset) + [24]
        top += select.isEmpty ? [] : Tests.operand(selectOffset) + [12, 37]
        return [2, 0, 5] + Build.be16(topSize) + top + index([]) + store + characters + select + index(dictionaries) + privates
    }

    static func outline(
        _ charstring: [UInt8],
        store: [UInt8] = [],
        variation: Int = 0,
        local: [[UInt8]] = []
    ) throws(ISO.`14496`.`22`.Outline.Error) -> [[String]] {
        Build.describe(try Build.font(cff: table([charstring], store: store, fonts: [(variation, local)])).outline(for: 0))
    }

    static let weights = store(regions: [[0, 16384, 16384], [-16384, -16384, 0], [0, 0, 0]], data: [[0, 1], [0], [2]])

    @Test
    func `An outline has no width, no endchar and no return`() throws {
        let charstring = Tests.program(Tests.numbers(10, 20), Tests.moveto, Tests.numbers(-107), [10])
        #expect(try Self.outline(charstring, local: [Tests.numbers(100, 0, 0, 100) + Tests.rlineto]) == Self.square)
        #expect(try Self.outline([]) == [])
        #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Self.outline(Tests.numbers(500, 10, 20) + Tests.moveto) }
    }

    @Test
    func `At the default position blend keeps the values and drops their deltas`() throws {
        let charstring = Tests.program(
            Tests.numbers(10, 20, 1, 2, 3, 4, 2),
            Self.blend,
            Tests.moveto,
            Tests.numbers(100, 0),
            Tests.numbers(0, 7, 8, 1),
            Self.blend,
            Tests.numbers(100),
            Tests.rlineto
        )
        #expect(try Self.outline(charstring, store: Self.weights) == Self.square)
    }

    @Test
    func `The region count comes from the private dictionary or from vsindex`() throws {
        let charstring = Tests.program(Tests.numbers(10, 20, 1, 2, 2), Self.blend, Tests.moveto, Tests.numbers(100, 0, 0, 100), Tests.rlineto)
        #expect(try Self.outline(charstring, store: Self.weights, variation: 1) == Self.square)
        #expect(try Self.outline(Tests.numbers(1) + Self.vsindex + charstring, store: Self.weights) == Self.square)
        #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Self.outline(charstring, store: Self.weights) }
    }

    @Test
    func `A region without a peak on any axis applies at the default position too`() throws {
        let charstring = Tests.program(Tests.numbers(9, 18, 1, 2, 2), Self.blend, Tests.moveto, Tests.numbers(100, 0, 0, 100), Tests.rlineto)
        #expect(try Self.outline(charstring, store: Self.weights, variation: 2) == Self.square)
    }

    @Test
    func `A variation index is set once, before any blend, and names data that is there`() {
        let blended = Tests.numbers(10, 1, 1) + Self.blend
        for charstring in [
            Tests.numbers(1) + Self.vsindex + Tests.numbers(1) + Self.vsindex,
            Tests.numbers(1) + Self.vsindex + blended + Tests.hmoveto + Tests.numbers(1) + Self.vsindex,
            Tests.numbers(3) + Self.vsindex,
            Tests.numbers(-1) + Self.vsindex,
        ] {
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Self.outline(charstring, store: Self.weights) }
        }
        #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Self.outline(blended, store: Self.weights, variation: 3) }
        #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Self.outline(blended) }
        #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) {
            try Self.outline(blended, store: Self.store(regions: [[0, 1, 1]], data: [[1]]))
        }
        #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Self.outline(Tests.numbers(-1) + Self.blend, store: Self.weights) }
    }

    @Test
    func `Each version refuses the operators of the other`() {
        for removed in [[11], [14], Tests.numbers(1, 2) + [12, 10], Tests.numbers(1) + [12, 18]] as [[UInt8]] {
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Self.outline(removed) }
        }
        for added in [Self.vsindex, Self.blend] {
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(Tests.numbers(0) + added + Tests.endchar) }
        }
    }

    @Test
    func `The stack holds 513 numbers`() throws {
        let full = (0..<513).flatMap { _ in Tests.n(1) }
        #expect(try Self.outline(Tests.origin + full + [6]).first?.count == 516)
        #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Self.outline(Tests.origin + full + Tests.n(1) + [6]) }
    }

    @Test
    func `A glyph takes the subroutines of the font that the ranges select`() throws {
        let call = Tests.origin + Tests.numbers(-107) + [10]
        let fonts = [(variation: 0, local: [Tests.numbers(1, 0) + Tests.rlineto]), (variation: 0, local: [Tests.numbers(2, 0) + Tests.rlineto])]
        let select = [4] + Build.be32(2) + Build.be32(0) + Build.be16(0) + Build.be32(1) + Build.be16(1) + Build.be32(3)
        let font = Build.font(cff: Self.table([call, call, call, call], select: select, fonts: fonts))
        #expect(Build.describe(try font.outline(for: 0)) == [["M 0 0", "L 1 0", "L 0 0", "Z"]])
        #expect(Build.describe(try font.outline(for: 2)) == [["M 0 0", "L 2 0", "L 0 0", "Z"]])
        #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try font.outline(for: 3) }
        #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Build.font(cff: Self.table([call], fonts: fonts)).outline(for: 0) }
    }

    @Test
    func `A table cut short anywhere is refused and never read past its end`() {
        let whole = Self.table([Tests.numbers(10, 20, 1, 2, 3, 4, 2) + Self.blend + Tests.moveto + Tests.numbers(1, 1) + Tests.rlineto], store: Self.weights)
        #expect(throws: Never.self) { try Build.font(cff: whole).outline(for: 0) }
        for count in whole.indices {
            #expect(throws: ISO.`14496`.`22`.Outline.Error.self) { try Build.font(cff: Array(whole.prefix(count))).outline(for: 0) }
        }
    }
}
