public import Byte
import Product_Macro

extension ISO.`14496`.`22` {

    @Memberwise
    public struct FontFile: Sendable, Equatable {

        public let data: [Byte]

        public let head: HeadTable

        public let hhea: HheaTable

        public let hmtx: HmtxTable

        public let maxp: MaxpTable

        public let cmap: CmapTable

        public let name: NameTable

        public let post: PostTable

        @Default(nil) public let os2: OS2?

        @Default(nil) public let loca: LocaTable?

        @Default(nil) public let glyf: GlyfTable?

        @Default(nil) public let cff: CFF?

        @Default(nil) public let kern: Kern?

        @Default(nil) public let gpos: GPOS?
    }
}

extension ISO.`14496`.`22`.FontFile {

    public var postScriptName: String {
        name.postScriptName ?? name.fontFamily ?? "Unknown"
    }

    public var unitsPerEm: UInt16 {
        head.unitsPerEm
    }

    public var ascender: Int16 {
        hhea.ascender
    }

    public var descender: Int16 {
        hhea.descender
    }

    public var lineGap: Int16 {
        hhea.lineGap
    }

    public var numGlyphs: UInt16 {
        maxp.numGlyphs
    }

    public var isFixedPitch: Bool {
        post.isFixedPitch
    }

    public func glyphIndex(for codePoint: UInt32) -> UInt16? {
        cmap.glyphIndex(for: codePoint)
    }

    public func advanceWidth(for glyphIndex: UInt16) -> UInt16 {
        hmtx.advanceWidth(for: glyphIndex)
    }

    public func advanceWidth(for codePoint: UInt32) -> UInt16 {
        guard let glyphIndex = glyphIndex(for: codePoint) else {

            return hmtx.advanceWidth(for: 0)
        }
        return advanceWidth(for: glyphIndex)
    }
}

extension ISO.`14496`.`22`.FontFile: Swift.Hashable {}
