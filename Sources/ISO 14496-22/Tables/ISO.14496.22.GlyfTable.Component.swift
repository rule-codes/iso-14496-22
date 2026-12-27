extension ISO.`14496`.`22`.GlyfTable {

    struct Component {

        let flags: UInt16

        let glyph: UInt16
    }
}

extension ISO.`14496`.`22`.GlyfTable.Component {

    init?(_ bytes: ISO.`14496`.`22`.Bytes) {
        do throws(ISO.`14496`.`22`.Outline.Error) {
            self.init(
                flags: try bytes.integer(at: 0, or: ISO.`14496`.`22`.Outline.Error.malformed),
                glyph: try bytes.integer(at: 2, or: ISO.`14496`.`22`.Outline.Error.malformed)
            )
        } catch {
            return nil
        }
    }

    var size: Int {
        let arguments = flags & 0x0001 != 0 ? 4 : 2
        let scale = flags & 0x0008 != 0 ? 2 : flags & 0x0040 != 0 ? 4 : flags & 0x0080 != 0 ? 8 : 0
        return 4 + arguments + scale
    }

    var isLast: Bool {
        flags & 0x0020 == 0
    }
}
