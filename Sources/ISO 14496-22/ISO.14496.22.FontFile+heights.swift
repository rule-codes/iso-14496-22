import Geometry
import Numeric

extension ISO.`14496`.`22`.FontFile {

    public var sxHeight: Int16? {
        get throws(ISO.`14496`.`22`.Outline.Error) {
            try height(given: os2?.sxHeight, measuring: 0x78)
        }
    }

    public var sCapHeight: Int16? {
        get throws(ISO.`14496`.`22`.Outline.Error) {
            try height(given: os2?.sCapHeight, measuring: 0x48)
        }
    }

    public var isMonospaced: Bool {
        isFixedPitch || os2?.classification.isMonospaced == true
    }

    func height(given: Int16?, measuring codePoint: UInt32) throws(ISO.`14496`.`22`.Outline.Error) -> Int16? {
        if let given, given > 0 { return given }
        guard let index = glyphIndex(for: codePoint) else { return nil }
        guard let box = try outline(for: index).boundingBox, box.ury.underlying > 0 else { return nil }
        return Int16(exactly: box.ury.underlying.rounded())
    }
}
