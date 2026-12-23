extension ISO.`14496`.`22`.FontSubsetter {

    public enum SubsetError: Swift::Error {
        case missingTables(String)
        case invalidGlyph(String)
        case buildFailed(String)
    }
}

extension ISO.`14496`.`22`.FontSubsetter.SubsetError: Swift.Equatable {}
extension ISO.`14496`.`22`.FontSubsetter.SubsetError: Swift.Hashable {}
