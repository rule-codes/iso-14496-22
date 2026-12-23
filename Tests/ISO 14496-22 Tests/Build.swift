import Byte
import Geometry

@testable import ISO_14496_22

enum Build {
    typealias Path = Geometry<Double, ISO.`14496`.`22`.Unit>.Path

    static func be16(_ value: Int) -> [UInt8] {
        [UInt8(truncatingIfNeeded: value >> 8), UInt8(truncatingIfNeeded: value)]
    }

    static func be32(_ value: Int) -> [UInt8] {
        be16(value >> 16) + be16(value)
    }

    static func tag(_ text: String) -> [UInt8] {
        Array(text.utf8)
    }

    static func bytes(_ values: [UInt8]) -> [Byte] {
        values.map(Byte.init(_:))
    }

    static func number(_ value: Double) -> String {
        value == value.rounded() ? "\(Int(value))" : "\(value)"
    }

    static func describe(_ path: Path) -> [[String]] {
        path.subpaths.map { subpath in
            ["M \(number(subpath.start.x.underlying)) \(number(subpath.start.y.underlying))"]
                + subpath.segments.map { segment in
                    switch segment {
                    case .line(let line):
                        return "L \(number(line.end.x.underlying)) \(number(line.end.y.underlying))"

                    case .bezier(let bezier):
                        let points = bezier.controlPoints.dropFirst().map { "\(number($0.x.underlying)) \(number($0.y.underlying))" }
                        return (bezier.controlPoints.count == 3 ? "Q " : "C ") + points.joined(separator: " ")

                    default:
                        return "?"
                    }
                }
                + [subpath.isClosed ? "Z" : "open"]
        }
    }

    static func file(_ tables: [(tag: String, bytes: [UInt8])]) -> [Byte] {
        var offset = 12 + tables.count * 16
        var directory: [UInt8] = []
        for table in tables {
            directory += tag(table.tag) + be32(0) + be32(offset) + be32(table.bytes.count)
            offset += table.bytes.count
        }
        let header = be32(0x0001_0000) + be16(tables.count) + be16(0) + be16(0) + be16(0)
        return bytes(header + directory + tables.flatMap(\.bytes))
    }

    static func font(
        glyphs: [[UInt8]] = [],
        bearings: [Int16] = [],
        cff: [UInt8]? = nil,
        kern: [UInt8]? = nil,
        gpos: [UInt8]? = nil
    ) -> ISO.`14496`.`22`.FontFile {
        let count = UInt16(max(glyphs.count, 1))
        let offsets = glyphs.reduce(into: [UInt32(0)]) { $0.append(($0.last ?? 0) + UInt32($1.count)) }
        return ISO.`14496`.`22`.FontFile(
            data: [],
            head: ISO.`14496`.`22`.HeadTable(),
            hhea: ISO.`14496`.`22`.HheaTable(ascender: 800, descender: -200, lineGap: 0, advanceWidthMax: 1000, numberOfHMetrics: count),
            hmtx: ISO.`14496`.`22`.HmtxTable(
                hMetrics: (0..<Int(count)).map { index in
                    ISO.`14496`.`22`.LongHorMetric(advanceWidth: 1000, leftSideBearing: index < bearings.count ? bearings[index] : 0)
                },
                leftSideBearings: [],
                numberOfHMetrics: count
            ),
            maxp: ISO.`14496`.`22`.MaxpTable(numGlyphs: count),
            cmap: ISO.`14496`.`22`.CmapTable(version: 0, encodingRecords: [], unicodeMapping: [:]),
            name: ISO.`14496`.`22`.NameTable(format: 0, nameRecords: [], strings: [:]),
            post: ISO.`14496`.`22`.PostTable(
                version: ISO.`14496`.`22`.Fixed(integer: 3, fraction: 0),
                italicAngle: 0,
                underlinePosition: -100,
                underlineThickness: 50,
                isFixedPitch: false
            ),
            loca: glyphs.isEmpty ? nil : ISO.`14496`.`22`.LocaTable(offsets: offsets),
            glyf: glyphs.isEmpty ? nil : ISO.`14496`.`22`.GlyfTable(data: bytes(glyphs.flatMap { $0 }), tableOffset: 0),
            cff: cff.map { ISO.`14496`.`22`.CFF(data: bytes($0)) },
            kern: kern.map { ISO.`14496`.`22`.Kern(data: bytes($0)) },
            gpos: gpos.map { ISO.`14496`.`22`.GPOS(data: bytes($0)) }
        )
    }
}
