extension ISO.`14496`.`22`.Outline {

    public enum Error: Swift::Error, Hashable {

        case absent

        case budget

        case glyph(UInt16)

        case malformed

        case nesting

        case stack

        case unsupported(Feature)
    }
}
