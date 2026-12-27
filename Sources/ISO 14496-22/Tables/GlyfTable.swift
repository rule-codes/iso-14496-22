public import Byte

extension ISO.`14496`.`22` {
    public struct GlyfTable: Sendable, Equatable {
        public let data: [Byte]

        public let tableOffset: UInt32

        public init(data: [Byte], tableOffset: UInt32) {
            self.data = data
            self.tableOffset = tableOffset
        }
    }
}

extension ISO.`14496`.`22`.GlyfTable {
    public func glyphData(start: UInt32, end: UInt32) -> [Byte]? {
        let startIndex = Int(start)
        let endIndex = Int(end)
        guard startIndex <= endIndex, endIndex <= data.count else { return nil }
        if startIndex == endIndex { return [] }
        return Array(data[startIndex..<endIndex])
    }

    public func isComposite(start: UInt32, end: UInt32) -> Bool {
        start < end && Self.isComposite(ISO.`14496`.`22`.Bytes(data).from(Int(start)))
    }

    public func componentGlyphIDs(start: UInt32, end: UInt32) -> [UInt16] {
        guard isComposite(start: start, end: end) else { return [] }

        var rest = ISO.`14496`.`22`.Bytes(data).prefix(Int(end)).from(Int(start) + 10)
        var components: [UInt16] = []
        while let component = Component(rest) {
            components.append(component.glyph)
            if component.isLast { break }
            rest = rest.from(component.size)
        }
        return components
    }
}

extension ISO.`14496`.`22`.GlyfTable {

    static func isComposite(_ glyph: ISO.`14496`.`22`.Bytes) -> Bool {
        guard glyph.count >= 2, let first = glyph.storage.first else { return false }
        return first.underlying >= 0x80
    }
}

extension ISO.`14496`.`22`.GlyfTable: Swift.Hashable {}
