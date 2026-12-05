internal import Binary
internal import Byte

extension ISO.`14496`.`22`.HeadTable {

    public struct Options: OptionSet, Sendable, Equatable {
        public let rawValue: UInt16

        public init(rawValue: UInt16) {
            self.rawValue = rawValue
        }
    }
}

extension ISO.`14496`.`22`.HeadTable.Options {

    public static let baselineAtY0 = Self(rawValue: 1 << 0)

    public static let leftSidebearingAtX0 = Self(rawValue: 1 << 1)

    public static let instructionsDependOnPointSize = Self(rawValue: 1 << 2)

    public static let forcePPEMToInteger = Self(rawValue: 1 << 3)

    public static let instructionsMayAlterAdvanceWidth = Self(rawValue: 1 << 4)
}

extension ISO.`14496`.`22`.HeadTable.Options {

    /// The two bytes of the `head` table's `flags` field, most significant first.
    var bytes: [Byte] { rawValue.bytes(endianness: .big) }
}

extension ISO.`14496`.`22`.HeadTable {

    @available(*, deprecated, renamed: "Options")
    public typealias Flags = Options
}
