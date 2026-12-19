extension ISO.`1449622`.FontSubsetter {

    public enum SubsetError: Swift::Error, Sendable {
        case missingTables(String)
        case invalidGlyph(String)
        case buildFailed(String)
    }
}
