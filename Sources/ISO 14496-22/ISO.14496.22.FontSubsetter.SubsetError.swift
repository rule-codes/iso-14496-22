extension ISO.`14496`.`22`.FontSubsetter {

    public enum SubsetError: Swift::Error, Sendable {
        case missingTables(String)
        case invalidGlyph(String)
        case buildFailed(String)
    }
}
