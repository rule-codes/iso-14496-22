extension ISO.`14496`.`22` {

    public struct Tag: Sendable, Hashable {

        public let value: UInt32

        public init(value: UInt32) {
            self.value = value
        }
    }
}

extension ISO.`14496`.`22`.Tag {

    public static let kern: Self = "kern"

    public static let `default`: Self = "DFLT"

    public static let latin: Self = "latn"
}

extension ISO.`14496`.`22`.Tag: ExpressibleByStringLiteral {

    public init(stringLiteral value: StaticString) {
        var packed: UInt32 = 0
        var count = 0
        for byte in value.description.utf8.prefix(4) {
            packed = packed << 8 | UInt32(byte < 0x80 ? byte : 0x20)
            count += 1
        }
        for _ in count..<4 {
            packed = packed << 8 | 0x20
        }
        self.init(value: packed)
    }
}

extension ISO.`14496`.`22`.Tag: CustomStringConvertible {

    public var description: String {
        String(decoding: [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: value >> $0) }, as: UTF8.self)
    }
}
