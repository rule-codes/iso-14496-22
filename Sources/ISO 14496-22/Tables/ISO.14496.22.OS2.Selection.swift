extension ISO.`14496`.`22`.OS2 {

    public struct Selection: OptionSet, Sendable, Hashable {

        public let rawValue: UInt16

        public init(rawValue: UInt16) {
            self.rawValue = rawValue
        }
    }
}

extension ISO.`14496`.`22`.OS2.Selection {

    public static let italic = Self(rawValue: 1 << 0)

    public static let underscore = Self(rawValue: 1 << 1)

    public static let negative = Self(rawValue: 1 << 2)

    public static let outlined = Self(rawValue: 1 << 3)

    public static let strikeout = Self(rawValue: 1 << 4)

    public static let bold = Self(rawValue: 1 << 5)

    public static let regular = Self(rawValue: 1 << 6)

    public static let useTypoMetrics = Self(rawValue: 1 << 7)

    public static let wws = Self(rawValue: 1 << 8)

    public static let oblique = Self(rawValue: 1 << 9)
}
