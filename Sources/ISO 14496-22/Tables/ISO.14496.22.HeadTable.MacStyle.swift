internal import Binary
internal import Byte

extension ISO.`14496`.`22`.HeadTable {

    public struct MacStyle: OptionSet, Sendable, Equatable {
        public let rawValue: UInt16

        public init(rawValue: UInt16) {
            self.rawValue = rawValue
        }
    }
}

extension ISO.`14496`.`22`.HeadTable.MacStyle {

    public static let bold = Self(rawValue: 1 << 0)

    public static let italic = Self(rawValue: 1 << 1)

    public static let underline = Self(rawValue: 1 << 2)

    public static let outline = Self(rawValue: 1 << 3)

    public static let shadow = Self(rawValue: 1 << 4)

    public static let condensed = Self(rawValue: 1 << 5)

    public static let extended = Self(rawValue: 1 << 6)
}

extension ISO.`14496`.`22`.HeadTable.MacStyle {

    /// The two bytes of the `head` table's `macStyle` field, most significant first.
    var bytes: [Byte] { rawValue.bytes(endianness: .big) }
}
