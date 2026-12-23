extension ISO.`14496`.`22` {
    public struct NameTable: Sendable, Equatable {
        public let format: UInt16

        public let nameRecords: [NameRecord]

        public let strings: [NameID: String]

        public init(format: UInt16, nameRecords: [NameRecord], strings: [NameID: String]) {
            self.format = format
            self.nameRecords = nameRecords
            self.strings = strings
        }
    }
}

extension ISO.`14496`.`22`.NameTable {
    public var fontFamily: String? { strings[.fontFamily] }

    public var postScriptName: String? { strings[.postScriptName] }
}

extension ISO.`14496`.`22`.NameTable: Swift.Hashable {}
