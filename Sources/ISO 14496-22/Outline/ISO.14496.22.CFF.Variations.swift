extension ISO.`14496`.`22`.CFF {

    struct Variations {

        let store: ISO.`14496`.`22`.Bytes

        init(_ bytes: ISO.`14496`.`22`.Bytes) throws(ISO.`14496`.`22`.Outline.Error) {
            store = bytes.from(2)
            guard try store.u16(0, or: ISO.`14496`.`22`.Outline.Error.malformed) == 1 else { throw .malformed }
        }
    }
}

extension ISO.`14496`.`22`.CFF.Variations {

    func scalars(
        _ index: Int,
        work: inout ISO.`14496`.`22`.Outline.Work
    ) throws(ISO.`14496`.`22`.Outline.Error) -> [Double] {
        guard index >= 0, index < (try store.u16(6, or: ISO.`14496`.`22`.Outline.Error.malformed)) else { throw .malformed }
        let data = store.from(try store.size(8 + index * 4, or: ISO.`14496`.`22`.Outline.Error.malformed))
        let count = try data.u16(4, or: ISO.`14496`.`22`.Outline.Error.malformed)
        guard count < ISO.`14496`.`22`.CFF.Version.two.stackLimit else { throw .stack }

        let regions = store.from(try store.size(2, or: ISO.`14496`.`22`.Outline.Error.malformed))
        let axes = try regions.u16(0, or: ISO.`14496`.`22`.Outline.Error.malformed)
        let total = try regions.u16(2, or: ISO.`14496`.`22`.Outline.Error.malformed)
        try work.spend(count * axes)
        return try (0..<count).map { position throws(ISO.`14496`.`22`.Outline.Error) in
            let region = try data.u16(6 + position * 2, or: ISO.`14496`.`22`.Outline.Error.malformed)
            guard region < total else { throw .malformed }
            guard let bounds = regions.part(at: 4 + region * axes * 6, count: axes * 6) else { throw .malformed }
            return try Self.appliesAtDefault(bounds, axes: axes) ? 1 : 0
        }
    }

    private static func appliesAtDefault(_ region: ISO.`14496`.`22`.Bytes, axes: Int) throws(ISO.`14496`.`22`.Outline.Error) -> Bool {
        for axis in 0..<axes {
            let start = try region.i16(axis * 6, or: ISO.`14496`.`22`.Outline.Error.malformed)
            let peak = try region.i16(axis * 6 + 2, or: ISO.`14496`.`22`.Outline.Error.malformed)
            let end = try region.i16(axis * 6 + 4, or: ISO.`14496`.`22`.Outline.Error.malformed)
            let isIgnored = peak == 0 || start > peak || peak > end || (start < 0 && end > 0)
            guard isIgnored else { return false }
        }
        return true
    }
}
