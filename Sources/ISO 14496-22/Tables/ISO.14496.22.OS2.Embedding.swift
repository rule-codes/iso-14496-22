extension ISO.`14496`.`22`.OS2 {

    public struct Embedding: OptionSet, Sendable, Hashable {

        public let rawValue: UInt16

        public init(rawValue: UInt16) {
            self.rawValue = rawValue
        }
    }
}

extension ISO.`14496`.`22`.OS2.Embedding {

    public static let restricted = Self(rawValue: 1 << 1)

    public static let previewAndPrint = Self(rawValue: 1 << 2)

    public static let editable = Self(rawValue: 1 << 3)

    public static let noSubsetting = Self(rawValue: 1 << 8)

    public static let bitmapOnly = Self(rawValue: 1 << 9)

    public var isInstallable: Bool {
        rawValue & 0x000F == 0
    }
}
