extension ISO.`1449622`.FontSubsetter {

    public enum SubsetError: Swift::Error {
        case missingTables(String)
        case invalidGlyph(String)
        case buildFailed(String)
    }
}

extension ISO.`1449622`.FontSubsetter.SubsetError: Swift.Equatable {}
extension ISO.`1449622`.FontSubsetter.SubsetError: Swift.Hashable {}
