import Byte
import Geometry
import Testing

@testable import ISO_14496_22

enum `ISO.14496.22.CFF Tests` {}

extension `ISO.14496.22.CFF Tests` {
    static func index(_ objects: [[UInt8]]) -> [UInt8] {
        guard !objects.isEmpty else { return [0, 0] }
        let offsets = objects.reduce(into: [1]) { $0.append(($0.last ?? 1) + $1.count) }
        return Build.be16(objects.count) + [2] + offsets.flatMap(Build.be16) + objects.flatMap { $0 }
    }

    static func operand(_ value: Int) -> [UInt8] {
        [29] + Build.be32(value)
    }

    static func n(_ value: Int) -> [UInt8] {
        (-107...107).contains(value) ? [UInt8(value + 139)] : [28] + Build.be16(value)
    }

    static func program(_ parts: [UInt8]...) -> [UInt8] {
        parts.flatMap { $0 }
    }

    static func numbers(_ values: Int...) -> [UInt8] {
        values.flatMap(n)
    }

    static let prefix: [UInt8] = [1, 0, 4, 2] + index([Array("F".utf8)])

    static func table(_ charstrings: [[UInt8]], global: [[UInt8]] = [], local: [[UInt8]] = []) -> [UInt8] {
        let strings = index([])
        let globals = index(global)
        let characters = index(charstrings)
        let charStringsOffset = prefix.count + 7 + 17 + strings.count + globals.count
        let dictionary = local.isEmpty ? [] : operand(6) + [19]
        let top = operand(charStringsOffset) + [17] + operand(dictionary.count) + operand(charStringsOffset + characters.count) + [18]
        return prefix + index([top]) + strings + globals + characters + dictionary + (local.isEmpty ? [] : index(local))
    }

    static func keyed(_ charstrings: [[UInt8]], select: [UInt8], locals: [[[UInt8]]]) -> [UInt8] {
        let strings = index([])
        let globals = index([])
        let characters = index(charstrings)
        let charStringsOffset = prefix.count + 7 + 20 + strings.count + globals.count
        let selectOffset = charStringsOffset + characters.count
        let arrayOffset = selectOffset + select.count
        let arraySize = 3 + (locals.count + 1) * 2 + locals.count * 11
        var privates: [UInt8] = []
        var fonts: [[UInt8]] = []
        for local in locals {
            fonts.append(operand(6) + operand(arrayOffset + arraySize + privates.count) + [18])
            privates += operand(6) + [19] + index(local)
        }
        let top = operand(charStringsOffset) + [17] + operand(arrayOffset) + [12, 36] + operand(selectOffset) + [12, 37]
        return prefix + index([top]) + strings + globals + characters + select + index(fonts) + privates
    }

    static func custom(_ top: (Int) -> [UInt8], _ body: [UInt8]) -> [UInt8] {
        let offset = prefix.count + 7 + top(0).count + 4
        return prefix + index([top(offset)]) + [0, 0, 0, 0] + body
    }

    static func outline(_ charstring: [UInt8], global: [[UInt8]] = [], local: [[UInt8]] = []) throws(ISO.`14496`.`22`.Outline.Error) -> [[String]] {
        Build.describe(try Build.font(cff: table([charstring], global: global, local: local)).outline(for: 0))
    }

    static let moveto: [UInt8] = [21]
    static let hmoveto: [UInt8] = [22]
    static let vmoveto: [UInt8] = [4]
    static let rlineto: [UInt8] = [5]
    static let endchar: [UInt8] = [14]
    static let origin: [UInt8] = numbers(0, 0) + moveto
}

extension `ISO.14496.22.CFF Tests` {
    @Suite
    struct `Path operators` {
        typealias Tests = `ISO.14496.22.CFF Tests`

        @Test
        func `Lines are relative, and every subpath is closed back to its start`() throws {
            let charstring = Tests.program(
                Tests.numbers(10, 20),
                Tests.moveto,
                Tests.numbers(100, 0, 0, 100, -100, 0),
                Tests.rlineto,
                Tests.numbers(200, -100),
                Tests.moveto,
                Tests.numbers(10, 10),
                Tests.rlineto,
                Tests.endchar
            )
            #expect(
                try Tests.outline(charstring) == [
                    ["M 10 20", "L 110 20", "L 110 120", "L 10 120", "L 10 20", "Z"],
                    ["M 210 20", "L 220 30", "L 210 20", "Z"],
                ]
            )
        }

        @Test
        func `A leading width is not a coordinate, on any of the operators that may carry it`() throws {
            let line = Tests.program(Tests.numbers(10, 10), Tests.rlineto, Tests.endchar)
            let expected = [["M 10 20", "L 20 30", "L 10 20", "Z"]]
            #expect(try Tests.outline(Tests.program(Tests.numbers(500, 10, 20), Tests.moveto, line)) == expected)
            #expect(try Tests.outline(Tests.program(Tests.numbers(10, 20), Tests.moveto, line)) == expected)
            let horizontal = [["M 10 0", "L 20 10", "L 10 0", "Z"]]
            #expect(try Tests.outline(Tests.program(Tests.numbers(500, 10), Tests.hmoveto, line)) == horizontal)
            #expect(try Tests.outline(Tests.program(Tests.numbers(10), Tests.hmoveto, line)) == horizontal)
            let vertical = [["M 0 10", "L 10 20", "L 0 10", "Z"]]
            #expect(try Tests.outline(Tests.program(Tests.numbers(500, 10), Tests.vmoveto, line)) == vertical)
            #expect(try Tests.outline(Tests.program(Tests.numbers(10), Tests.vmoveto, line)) == vertical)
            #expect(try Tests.outline(Tests.program(Tests.numbers(500, 1, 2), [1], Tests.numbers(10, 20), Tests.moveto, line)) == expected)
            #expect(try Tests.outline(Tests.program(Tests.numbers(500), Tests.endchar)).isEmpty)
            #expect(try Tests.outline(Tests.endchar).isEmpty)
        }

        @Test
        func `Horizontal and vertical lines alternate`() throws {
            let horizontal = Tests.program(Tests.origin, Tests.numbers(10, 20, 30), [6], Tests.endchar)
            #expect(try Tests.outline(horizontal) == [["M 0 0", "L 10 0", "L 10 20", "L 40 20", "L 0 0", "Z"]])
            let vertical = Tests.program(Tests.origin, Tests.numbers(10, 20, 30), [7], Tests.endchar)
            #expect(try Tests.outline(vertical) == [["M 0 0", "L 0 10", "L 20 10", "L 20 40", "L 0 0", "Z"]])
        }

        @Test(
            arguments: [
                ([10, 0, 10, 10, 0, 10], 8, ["C 10 0 20 10 20 20"]),
                ([10, 0, 10, 10, 0, 10, 1, 2, 3, 4, 5, 6], 8, ["C 10 0 20 10 20 20", "C 21 22 24 26 29 32"]),
                ([10, 20, 30, 40], 27, ["C 10 0 30 30 70 30"]),
                ([5, 10, 20, 30, 40], 27, ["C 10 5 30 35 70 35"]),
                ([5, 10, 20, 30, 40, 1, 2, 3, 4], 27, ["C 10 5 30 35 70 35", "C 71 35 73 38 77 38"]),
                ([10, 20, 30, 40], 26, ["C 0 10 20 40 20 80"]),
                ([5, 10, 20, 30, 40], 26, ["C 5 10 25 40 25 80"]),
                ([10, 20, 30, 40], 31, ["C 10 0 30 30 30 70"]),
                ([10, 20, 30, 40, 5], 31, ["C 10 0 30 30 35 70"]),
                ([10, 20, 30, 40, 1, 2, 3, 4], 31, ["C 10 0 30 30 30 70", "C 30 71 32 74 36 74"]),
                ([10, 20, 30, 40, 1, 2, 3, 4, 5], 31, ["C 10 0 30 30 30 70", "C 30 71 32 74 36 79"]),
                ([10, 20, 30, 40], 30, ["C 0 10 20 40 60 40"]),
                ([10, 20, 30, 40, 5], 30, ["C 0 10 20 40 60 45"]),
                ([10, 20, 30, 40, 1, 2, 3, 4], 30, ["C 0 10 20 40 60 40", "C 61 40 63 43 63 47"]),
                ([10, 0, 10, 10, 0, 10, 5, 5], 24, ["C 10 0 20 10 20 20", "L 25 25"]),
                ([5, 5, 10, 0, 10, 10, 0, 10], 25, ["L 5 5", "C 15 5 25 15 25 25"]),
            ] as [([Int], UInt8, [String])]
        )
        func `Curve operators`(arguments: [Int], code: UInt8, expected: [String]) throws {
            let charstring = Tests.program(Tests.origin, arguments.flatMap(Tests.n), [code], Tests.endchar)
            #expect(try Tests.outline(charstring) == [["M 0 0"] + expected + ["L 0 0", "Z"]])
        }

        @Test(
            arguments: [
                ([10, 0, 10, 10, 10, 0, 10, 0, 10, -10, 10, 0, 50], 35, ["C 10 0 20 10 30 10", "C 40 10 50 0 60 0"]),
                ([10, 10, 10, 10, 10, 10, 10], 34, ["C 10 0 20 10 30 10", "C 40 10 50 0 60 0"]),
                ([10, 2, 10, 8, 10, 10, 10, -7, 10], 36, ["C 10 2 20 10 30 10", "C 40 10 50 3 60 0"]),
                ([10, 2, 10, 8, 10, 0, 10, 0, 10, -7, 10], 37, ["C 10 2 20 10 30 10", "C 40 10 50 3 60 0"]),
                ([2, 10, 8, 10, 0, 10, 0, 10, -7, 10, 10], 37, ["C 2 10 10 20 10 30", "C 10 40 3 50 0 60"]),
            ] as [([Int], UInt8, [String])]
        )
        func `Flex operators are two curves`(arguments: [Int], code: UInt8, expected: [String]) throws {
            let charstring = Tests.program(Tests.numbers(100, 100), Tests.moveto, arguments.flatMap(Tests.n), [12, code], Tests.numbers(1, 1), Tests.rlineto, Tests.endchar)
            let moved = expected.map { segment in
                let parts = segment.split(separator: " ")
                return "C " + parts.dropFirst().map { "\((Int($0) ?? 0) + 100)" }.joined(separator: " ")
            }
            let last = moved[1].split(separator: " ").suffix(2).map { (Int($0) ?? 0) + 1 }
            #expect(try Tests.outline(charstring) == [["M 100 100"] + moved + ["L \(last[0]) \(last[1])", "L 100 100", "Z"]])
        }

        @Test
        func `Every curve is cubic and drawing before any move starts at the origin`() throws {
            let charstring = Tests.program(Tests.numbers(10, 0, 10, 10, 0, 10), [8], Tests.endchar)
            let path = try Build.font(cff: Tests.table([charstring])).outline(for: 0)
            #expect(Build.describe(path) == [["M 0 0", "C 10 0 20 10 20 20", "L 0 0", "Z"]])
            for case .bezier(let bezier) in path.subpaths.flatMap(\.segments) {
                #expect(bezier.controlPoints.count == 4)
            }
        }

        @Test
        func `A move with nothing drawn after it leaves no subpath`() throws {
            let charstring = Tests.program(Tests.origin, Tests.numbers(5, 5), Tests.moveto, Tests.numbers(1, 1), Tests.rlineto, Tests.numbers(9, 9), Tests.moveto, Tests.endchar)
            #expect(try Tests.outline(charstring) == [["M 5 5", "L 6 6", "L 5 5", "Z"]])
        }
    }
}

extension `ISO.14496.22.CFF Tests` {
    @Suite
    struct `Numbers, hints and subroutines` {
        typealias Tests = `ISO.14496.22.CFF Tests`

        @Test
        func `Every operand encoding is read`() throws {
            let charstring = Tests.program(
                [247, 0, 251, 0],
                Tests.moveto,
                [28, 0x03, 0xE8, 255, 0x00, 0x00, 0x80, 0x00],
                Tests.rlineto,
                [254, 255, 32],
                Tests.rlineto,
                Tests.endchar
            )
            #expect(try Tests.outline(charstring) == [["M 108 -108", "L 1108 -107.5", "L -23 -214.5", "L 108 -108", "Z"]])
        }

        @Test
        func `Stem hints are counted and the mask bytes that follow are skipped`() throws {
            let line = Tests.program(Tests.origin, Tests.numbers(10, 10), Tests.rlineto, Tests.endchar)
            let expected = [["M 0 0", "L 10 10", "L 0 0", "Z"]]
            #expect(try Tests.outline(Tests.program(Tests.numbers(10, 20), [18], Tests.numbers(5, 6), [19, 14], line)) == expected)
            #expect(try Tests.outline(Tests.program(Tests.numbers(500, 10, 20), [1], Tests.numbers(5, 6), [3], [20, 14], line)) == expected)
            let nine = (0..<18).flatMap { _ in Tests.n(1) }
            #expect(try Tests.outline(Tests.program(nine, [18], [19, 14, 14], line)) == expected)
            #expect(try Tests.outline(Tests.program(Tests.numbers(1, 2), [23], [19, 14], line)) == expected)
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(Tests.program(nine, [18], [19, 14])) }
        }

        @Test
        func `Subroutine numbers are biased by 107 and local and global ones are kept apart`() throws {
            let local: [[UInt8]] = [Tests.program(Tests.numbers(10, 10), Tests.rlineto, [11])]
            let global: [[UInt8]] = [Tests.program(Tests.numbers(20, 0), Tests.rlineto, [11]), Tests.program(Tests.numbers(0, 5), Tests.rlineto, Tests.endchar)]
            let charstring = Tests.program(Tests.origin, Tests.numbers(-107), [10], Tests.numbers(-107), [29], Tests.numbers(-106), [29], Tests.numbers(99, 99), Tests.rlineto)
            #expect(try Tests.outline(charstring, global: global, local: local) == [["M 0 0", "L 10 10", "L 30 10", "L 30 15", "L 0 0", "Z"]])
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(charstring, global: global) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) {
                try Tests.outline(Tests.program(Tests.origin, Tests.numbers(-105), [29], Tests.endchar), global: global)
            }
        }

        @Test
        func `Subroutines nest ten deep and no deeper`() throws {
            func chain(_ count: Int) -> [[UInt8]] {
                (0..<count).map { $0 == count - 1 ? Tests.endchar : Tests.program(Tests.n($0 + 1 - 107), [29]) }
            }
            let charstring = Tests.program(Tests.numbers(-107), [29])
            #expect(try Tests.outline(charstring, global: chain(10)).isEmpty)
            #expect(throws: ISO.`14496`.`22`.Outline.Error.nesting) { try Tests.outline(charstring, global: chain(11)) }
        }

        @Test
        func `Subroutines that call one another many times are refused, not run to the end`() {
            let levels: [[UInt8]] = (0..<9).map { level in
                Array([[UInt8]](repeating: Tests.program(Tests.n(level + 1 - 107), [29]), count: 10).joined()) + [11]
            }
            let global: [[UInt8]] = levels + [[11]]
            let charstring = Tests.program(Tests.numbers(-107), [29], Tests.endchar)
            #expect(throws: ISO.`14496`.`22`.Outline.Error.budget) { try Tests.outline(charstring, global: global) }
        }

        @Test(
            arguments: [
                ([3, 4], [[12, 10]], 7.0), ([3, 4], [[12, 11]], -1), ([3, 4], [[12, 24]], 12), ([12, 4], [[12, 12]], 3),
                ([3], [[12, 14]], -3), ([-3], [[12, 9]], 3), ([16], [[12, 26]], 4), ([5], [[12, 27], [12, 10]], 10),
                ([1, 2], [[12, 28], [12, 11]], 1), ([7, 8, 9, 2], [[12, 29], [12, 10], [12, 10], [12, 10]], 31),
                ([7, 8, -1], [[12, 29], [12, 10], [12, 10]], 23), ([1, 2, 3, 3, 1], [[12, 30], [12, 11], [12, 11]], 4),
                ([1, 2, 3, 3, -1], [[12, 30], [12, 11], [12, 12]], 1), ([1, 2, 3, 3, 4], [[12, 30], [12, 11], [12, 11]], 4),
                ([42, 0], [[12, 20], [139], [12, 21]], 42), ([10, 20, 1, 2], [[12, 22]], 10), ([10, 20, 3, 2], [[12, 22]], 20),
                ([10, 20, 2, 2], [[12, 22]], 10), ([1, 0], [[12, 3]], 0), ([2, 3], [[12, 3]], 1), ([1, 0], [[12, 4]], 1),
                ([0, 0], [[12, 4]], 0), ([0], [[12, 5]], 1), ([7], [[12, 5]], 0), ([5, 5], [[12, 15]], 1), ([5, 6], [[12, 15]], 0),
                ([9, 1], [[12, 18]], 9), ([1, 2], [[12, 12]], 0.5),
            ] as [([Int], [[UInt8]], Double)]
        )
        func `Arithmetic, storage and conditional operators`(operands: [Int], operators: [[UInt8]], expected: Double) throws {
            let charstring = Tests.program(operands.flatMap(Tests.n), operators.flatMap { $0 }, Tests.numbers(0), Tests.moveto, Tests.numbers(1, 1), Tests.rlineto, Tests.endchar)
            #expect(try Tests.outline(charstring).first?.first == "M \(Build.number(expected)) 0")
        }
    }
}

extension `ISO.14496.22.CFF Tests` {
    @Suite
    struct `Fonts and refusals` {
        typealias Tests = `ISO.14496.22.CFF Tests`

        @Test
        func `A CID-keyed font takes each glyph's local subroutines from its font dictionary, by either select format`() throws {
            let call = Tests.program(Tests.origin, Tests.numbers(-107), [10], Tests.endchar)
            let locals: [[[UInt8]]] = [
                [Tests.program(Tests.numbers(10, 0), Tests.rlineto, [11])], [Tests.program(Tests.numbers(0, 20), Tests.rlineto, [11])],
            ]
            let byGlyph: [UInt8] = [0, 0, 1, 0]
            let byRange: [UInt8] = [3] + Build.be16(3) + Build.be16(0) + [0] + Build.be16(1) + [1] + Build.be16(2) + [0] + Build.be16(3)
            for select in [byGlyph, byRange] {
                let font = Build.font(cff: Tests.keyed([call, call, call], select: select, locals: locals))
                #expect(Build.describe(try font.outline(for: 0)) == [["M 0 0", "L 10 0", "L 0 0", "Z"]])
                #expect(Build.describe(try font.outline(for: 1)) == [["M 0 0", "L 0 20", "L 0 0", "Z"]])
                #expect(Build.describe(try font.outline(for: 2)) == [["M 0 0", "L 10 0", "L 0 0", "Z"]])
            }
        }

        @Test
        func `A glyph the font does not have is named`() {
            let font = Build.font(cff: Tests.table([Tests.endchar, Tests.endchar]))
            #expect(throws: ISO.`14496`.`22`.Outline.Error.glyph(2)) { try font.outline(for: 2) }
        }

        @Test
        func `Random, the four-argument endchar and CFF2 are refused by name`() {
            #expect(throws: ISO.`14496`.`22`.Outline.Error.unsupported(.random)) { try Tests.outline(Tests.program([12, 23], Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.unsupported(.accent)) {
                try Tests.outline(Tests.program(Tests.numbers(0, 0, 65, 96), Tests.endchar))
            }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.unsupported(.accent)) {
                try Tests.outline(Tests.program(Tests.numbers(500, 0, 0, 65, 96), Tests.endchar))
            }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.unsupported(.cff2)) { try Build.font(cff: [2, 0, 5, 0, 0]).outline(for: 0) }
        }

        @Test
        func `The stack holds 48 numbers and operators need their operands`() {
            let full = (0..<48).flatMap { _ in Tests.n(1) }
            #expect(throws: Never.self) { try Tests.outline(Tests.program(Tests.origin, full, Tests.rlineto, Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Tests.outline(Tests.program(full, Tests.n(1), Tests.rlineto, Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Tests.outline(Tests.program([12, 10], Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Tests.outline(Tests.program(Tests.numbers(1), Tests.moveto, Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Tests.outline(Tests.program(Tests.origin, Tests.numbers(1, 2, 3), Tests.rlineto, Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.stack) { try Tests.outline(Tests.program(Tests.origin, Tests.numbers(1, 2, 3), [8], Tests.endchar)) }
        }

        @Test
        func `A charstring without endchar, a reserved operator and a cut-off table are malformed`() {
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(Tests.program(Tests.origin, Tests.numbers(1, 1), Tests.rlineto)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(Tests.program(Tests.origin, [11])) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(Tests.program([2], Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(Tests.program([12, 99], Tests.endchar)) }
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Tests.outline(Tests.program(Tests.origin, [28, 1])) }
            let table = Tests.table([Tests.program(Tests.origin, Tests.numbers(1, 1), Tests.rlineto, Tests.endchar)])
            for length in table.indices {
                #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Build.font(cff: Array(table.prefix(length))).outline(for: 0) }
            }
            #expect(throws: Never.self) { try Build.font(cff: table).outline(for: 0) }
        }
    }
}

extension `ISO.14496.22.CFF Tests` {
    @Suite
    struct `Dictionary operands` {

        @Test(arguments: [[30, 0xE2, 0xA2, 0x5F], [30, 0x25, 0xFF]] as [[UInt8]])
        func `A real number ends at its end nibble, so the next operand is read whole`(real: [UInt8]) throws {
            let data = Build.bytes(real + [144, 17])
            let dictionary = try ISO.`14496`.`22`.CFF.Dictionary(ISO.`14496`.`22`.Bytes(data))

            #expect(dictionary.offset(17) == 5)
        }
    }
}

extension `ISO.14496.22.CFF Tests` {
    @Suite
    struct `Limits and invalid data` {
        typealias Tests = `ISO.14496.22.CFF Tests`

        typealias Outline = ISO.`14496`.`22`.Outline

        static let line = Tests.program(Tests.origin, Tests.numbers(10, 10), Tests.rlineto, Tests.endchar)

        static let drawn = [["M 0 0", "L 10 10", "L 0 0", "Z"]]

        static let largest = Tests.program(
            Tests.numbers(4096),
            [12, 27, 12, 24, 12, 27, 12, 24],
            Tests.numbers(32),
            [12, 24],
            Tests.numbers(1),
            [12, 11],
            Tests.numbers(1024),
            [12, 24]
        )

        static func crowded(_ charstring: [UInt8], count: Int) -> [UInt8] {
            let offsets = [1] + [Int](repeating: Self.line.count + 1, count: count)
            let globals = Build.be16(count) + [4] + offsets.flatMap(Build.be32) + Self.line
            let start = Tests.prefix.count + 7 + 6 + 2 + globals.count
            return Tests.prefix + Tests.index([Tests.operand(start) + [17]]) + [0, 0] + globals + Tests.index([charstring])
        }

        @Test
        func `A subroutine number that overflows with its bias is refused, never a trap`() {
            #expect(throws: Outline.Error.stack) { try Build.font(cff: Self.crowded(Self.largest + [29], count: 1240)).outline(for: 0) }
            #expect(throws: Outline.Error.stack) { try Tests.outline(Tests.program([255, 0, 0, 0x80, 0], [29], Tests.endchar), global: [[11]]) }
        }

        @Test
        func `A roll turns by any distance that is a whole number`() throws {
            func rolled(_ turn: [UInt8]) throws(Outline.Error) -> String? {
                let line = Tests.program(Tests.numbers(10, 10), Tests.rlineto, Tests.endchar)
                return try Tests.outline(Tests.program(Tests.numbers(1, 2, 3), Tests.numbers(3), turn, [12, 30, 12, 18], Tests.moveto, line)).first?.first
            }
            #expect(try rolled(Tests.numbers(0)) == "M 1 2")
            #expect(try rolled(Tests.numbers(1)) == "M 3 1")
            #expect(try rolled(Tests.numbers(2)) == "M 2 3")
            #expect(try rolled(Tests.numbers(-1)) == "M 2 3")
            #expect(try rolled(Tests.numbers(-4)) == "M 2 3")
            #expect(try rolled(Tests.numbers(-3)) == "M 1 2")
            #expect(try rolled(Self.largest) == "M 3 1")
            #expect(throws: Outline.Error.stack) { try rolled([255, 0, 0, 0x80, 0]) }
        }

        @Test
        func `A roll of none does nothing, and one of more than the stack holds is refused`() throws {
            func rolled(_ size: Int) throws(Outline.Error) -> String? {
                try Tests.outline(Tests.program(Tests.numbers(1, 2, size, 1), [12, 30], Tests.moveto, Tests.numbers(1, 1), Tests.rlineto, Tests.endchar)).first?.first
            }
            #expect(try rolled(0) == "M 1 2")
            #expect(try rolled(2) == "M 2 1")
            #expect(throws: Outline.Error.stack) { try rolled(3) }
            #expect(throws: Outline.Error.stack) { try rolled(-1) }
        }

        @Test
        func `There are 32 transient places`() throws {
            func stored(_ place: Int) throws(Outline.Error) -> String? {
                try Tests.outline(
                    Tests.program(Tests.numbers(42, place), [12, 20], Tests.numbers(place), [12, 21], Tests.numbers(0), Tests.moveto, Tests.numbers(1, 1), Tests.rlineto, Tests.endchar)
                ).first?.first
            }
            #expect(try stored(0) == "M 42 0")
            #expect(try stored(31) == "M 42 0")
            for place in [-1, 32] {
                #expect(throws: Outline.Error.stack) { try stored(place) }
                #expect(throws: Outline.Error.stack) { try Tests.outline(Tests.program(Tests.numbers(place), [12, 21], Tests.endchar)) }
            }
        }

        @Test
        func `An index reaches the bottom of the stack and no further, and is a whole number`() throws {
            for index in [[255, 0, 0, 0x80, 0], Tests.numbers(2)] as [[UInt8]] {
                #expect(throws: Outline.Error.stack) { try Tests.outline(Tests.program(Tests.numbers(7, 8), index, [12, 29], Tests.endchar)) }
            }
            func summed(_ index: Int) throws(Outline.Error) -> String? {
                try Tests.outline(Tests.program(Tests.numbers(7, 8, index), [12, 29, 12, 10], Tests.moveto, Tests.numbers(10, 10), Tests.rlineto, Tests.endchar)).first?.first
            }
            #expect(try summed(0) == "M 7 16")
            #expect(try summed(1) == "M 7 15")
        }

        @Test
        func `The 49th number overflows the stack even when it is dropped`() {
            let full = (0..<48).flatMap { _ in Tests.n(1) }
            #expect(throws: Outline.Error.stack) { try Tests.outline(Tests.program(Tests.origin, full, Tests.n(1), [12, 18], Tests.rlineto, Tests.endchar)) }
        }

        @Test
        func `A charstring has at most 96 stem hints`() throws {
            let stems: [UInt8] = (0..<48).flatMap { _ in Tests.n(1) } + [18]
            let hints = stems + stems + stems + stems
            #expect(try Tests.outline(Tests.program(hints, [19], [UInt8](repeating: 14, count: 12), Self.line)) == Self.drawn)
            #expect(throws: Outline.Error.malformed) { try Tests.outline(Tests.program(hints, Tests.numbers(1, 1), [18], Self.line)) }
            #expect(throws: Outline.Error.malformed) { try Tests.outline(Tests.program(hints, stems, stems, stems, stems, stems, stems, stems, Self.line)) }
        }

        @Test
        func `Numbers before a mask are stem hints, and a subroutine may end with its mask`() throws {
            let eight: [UInt8] = (0..<16).flatMap { _ in Tests.n(1) } + [18]
            #expect(try Tests.outline(Tests.program(eight, Tests.numbers(1, 1), [19, 14, 14], Self.line)) == Self.drawn)
            #expect(try Tests.outline(Tests.program(eight, Tests.numbers(-107), [29], Self.line), global: [[19, 14]]) == Self.drawn)
        }

        @Test
        func `Drawing before any move starts at the origin, and dotsection draws nothing`() throws {
            #expect(try Tests.outline(Tests.program(Tests.numbers(10, 10), Tests.rlineto, Tests.endchar)) == Self.drawn)
            #expect(try Tests.outline(Tests.program(Tests.numbers(1, 2), [12, 0], Self.line)) == Self.drawn)
        }

        @Test
        func `A flex operator takes all its numbers and leaves none`() throws {
            let flex = Tests.program(Tests.origin, Tests.numbers(10, 10, 10, 10, 10, 10, 10), [12, 34])
            #expect(try Tests.outline(Tests.program(flex, Tests.numbers(5), [6], Tests.endchar))[0].suffix(3) == ["L 65 0", "L 0 0", "Z"])
            #expect(throws: Outline.Error.stack) { try Tests.outline(Tests.program(Tests.origin, Tests.numbers(1, 2, 3, 4, 5, 6, 7, 8), [12, 34], Tests.endchar)) }
            #expect(throws: Outline.Error.stack) { try Tests.outline(Tests.program(Tests.origin, Tests.numbers(1, 2, 3, 4, 5, 6), [12, 34], Tests.endchar)) }
        }

        @Test(
            arguments: [
                ([1, 2, 3], 21), ([1, 2], 22), ([1, 2], 4), ([1, 2], 14), ([], 5), ([], 6), ([], 8), ([1], 26), ([1, 2, 3, 4, 5, 6], 27), ([1, 2, 3], 30),
                ([1, 2, 3, 4, 5, 6], 31), ([1, 2, 3, 4, 5, 6], 24), ([1, 2, 3, 4, 5, 6, 7], 24), ([1, 2, 3, 4, 5, 6], 25), ([1, 2, 3, 4, 5, 6, 7], 25),
                ([1, 2, 3, 4, 5, 6, 7, 8, 9], 25),
            ] as [([Int], UInt8)]
        )
        func `An operator with too many or too few numbers is refused, never a trap`(operands: [Int], code: UInt8) {
            #expect(throws: Outline.Error.stack) { try Tests.outline(Tests.program(Tests.origin, operands.flatMap(Tests.n), [code], Tests.endchar)) }
        }

        @Test
        func `The bias grows with the number of subroutines`() throws {
            for (count, bias) in [(1239, 107), (1240, 1131), (33899, 1131), (33900, 32768)] {
                let table = Self.crowded(Tests.program([28], Build.be16(-bias), [29]), count: count)
                #expect(Build.describe(try Build.font(cff: table).outline(for: 0)) == Self.drawn)
            }
        }

        @Test
        func `A subroutine number one past the last is malformed, whatever bytes follow the index`() {
            #expect(throws: Outline.Error.malformed) { try Tests.outline(Tests.program(Tests.numbers(-106), [29], Tests.endchar), global: [[0, 3]]) }
            #expect(throws: Outline.Error.malformed) { try Tests.outline(Tests.program(Tests.numbers(-108), [10], Tests.endchar), local: [[11]]) }
        }

        @Test
        func `A table whose parts are missing or out of place is malformed, never a trap`() throws {
            let glyphs = Tests.index([Tests.endchar])
            func outline(_ top: (Int) -> [UInt8], _ body: [UInt8]) throws(Outline.Error) -> [[String]] {
                Build.describe(try Build.font(cff: Tests.custom(top, body)).outline(for: 0))
            }
            #expect(try outline({ Tests.operand($0) + [17] }, glyphs).isEmpty)
            #expect(try outline({ Tests.operand($0) + [17] + Tests.numbers(2) + [12, 6] }, glyphs).isEmpty)
            #expect(throws: Outline.Error.malformed) { try outline({ Tests.operand($0) + [17] + Tests.numbers(1) + [12, 6] }, glyphs) }
            #expect(throws: Outline.Error.malformed) { try outline({ _ in [] }, glyphs) }
            #expect(throws: Outline.Error.malformed) { try outline({ _ in Tests.operand(-1) + [17] }, glyphs) }
            #expect(throws: Outline.Error.malformed) { try outline({ Tests.operand($0) + [17] + Tests.operand($0) + [12, 36] }, glyphs) }
            #expect(throws: Outline.Error.malformed) { try outline({ Tests.operand($0) + [17] + Tests.numbers(1) + [18] }, glyphs) }
            #expect(throws: Outline.Error.malformed) { try outline({ Tests.operand($0) + [17] + Tests.numbers(-1, 1) + [18] }, glyphs) }
            #expect(throws: Outline.Error.malformed) { try outline({ Tests.operand($0) + [17] }, [0, 1, 5, 0, 0, 0, 0, 1, 0, 0, 0, 0, 2, 14]) }
            #expect(throws: Outline.Error.malformed) { try outline({ Tests.operand($0) + [17] }, [0, 1, 1, 0, 2, 14]) }
            #expect(throws: Outline.Error.malformed) { try outline({ Tests.operand($0) + [17] }, [0, 1, 1, 2, 1, 14]) }
            #expect(throws: Outline.Error.malformed) { try Build.font(cff: [0, 0, 4, 2]).outline(for: 0) }
            #expect(throws: Outline.Error.malformed) { try Build.font(cff: Tests.keyed([Tests.endchar], select: [7, 0], locals: [[[11]]])).outline(for: 0) }
            let gap: [UInt8] = [3] + Build.be16(1) + Build.be16(1) + [0] + Build.be16(2)
            #expect(throws: Outline.Error.malformed) { try Build.font(cff: Tests.keyed([Tests.endchar], select: gap, locals: [[[11]]])).outline(for: 0) }
        }
    }
}

extension `ISO.14496.22.CFF Tests` {
    @Suite
    struct `Dictionary numbers` {
        static func dictionary(_ data: [UInt8]) throws(ISO.`14496`.`22`.Outline.Error) -> ISO.`14496`.`22`.CFF.Dictionary {
            try ISO.`14496`.`22`.CFF.Dictionary(ISO.`14496`.`22`.Bytes(Build.bytes(data)))
        }

        @Test(
            arguments: [
                ([139], 0), ([32], -107), ([246], 107), ([247, 0], 108), ([250, 255], 1131), ([251, 0], -108), ([254, 255], -1131), ([28, 0xD8, 0xF0], -10000),
                ([29, 0xFF, 0xFE, 0x79, 0x60], -100_000), ([140, 30, 0x1F], 0),
            ] as [([UInt8], Int)]
        )
        func `Every operand encoding is read`(operand: [UInt8], expected: Int) throws {
            #expect(try Self.dictionary(operand + [17]).offset(17) == expected)
        }

        @Test
        func `A dictionary holds 48 operands for an operator, and reserved bytes are malformed`() throws {
            let full = [UInt8](repeating: 140, count: 48)
            #expect(try Self.dictionary(full + [17]).entries[17]?.count == 48)
            #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Self.dictionary(full + [140, 17]) }
            for reserved in [22, 27, 31, 255] as [UInt8] {
                #expect(throws: ISO.`14496`.`22`.Outline.Error.malformed) { try Self.dictionary([reserved]) }
            }
        }
    }
}
