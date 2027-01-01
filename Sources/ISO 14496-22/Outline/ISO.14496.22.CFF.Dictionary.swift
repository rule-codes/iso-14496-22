extension ISO.`14496`.`22`.CFF {

    struct Dictionary {

        var entries: [Int: [Int]] = [:]
    }
}

extension ISO.`14496`.`22`.CFF.Dictionary {

    static let charStrings = 17

    static let `private` = 18

    static let subroutines = 19

    static let variationIndex = 22

    static let variationStore = 24

    static let charstringType = 0x0C06

    static let fontArray = 0x0C24

    static let fontSelect = 0x0C25

    init(_ bytes: ISO.`14496`.`22`.Bytes, version: ISO.`14496`.`22`.CFF.Version) throws(ISO.`14496`.`22`.Outline.Error) {
        var rest = bytes
        var operands: [Int] = []
        operands.reserveCapacity(48)
        let lastOperator = version == .one ? 21 : Self.variationStore
        while !rest.isEmpty {
            let first = Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8)
            switch first {
            case 0...lastOperator:
                let key = first == 12 ? 0x0C00 | Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8) : first
                entries[key] = operands
                operands.removeAll(keepingCapacity: true)

            case 28:
                operands.append(Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int16))

            case 29:
                operands.append(Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int32))

            case 30:
                var pair: UInt8
                repeat {
                    pair = try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed)
                } while pair >> 4 != 0xF && pair & 0xF != 0xF
                operands.append(0)

            case 32...246:
                operands.append(first - 139)

            case 247...250:
                operands.append((first - 247) * 256 + Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8) + 108)

            case 251...254:
                operands.append(-(first - 251) * 256 - Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8) - 108)

            default:
                throw .malformed
            }
            guard operands.count <= version.stackLimit else { throw .malformed }
        }
    }

    func offset(_ key: Int) -> Int? {
        entries[key]?.last
    }
}
