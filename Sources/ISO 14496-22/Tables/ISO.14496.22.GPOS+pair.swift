extension ISO.`14496`.`22`.GPOS {

    public func pair(
        first: UInt16,
        second: UInt16,
        feature: ISO.`14496`.`22`.Tag = .kern,
        script: ISO.`14496`.`22`.Tag = .default,
        language: ISO.`14496`.`22`.Tag? = nil
    ) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Pair? {
        let bytes = ISO.`14496`.`22`.Bytes(data)
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS header too small")
        guard try bytes.u16(0, or: truncated) == 1 else { throw .unsupportedFormat("GPOS major version other than 1") }
        let scripts = bytes.from(try bytes.u16(4, or: truncated))
        let features = bytes.from(try bytes.u16(6, or: truncated))
        let lookups = bytes.from(try bytes.u16(8, or: truncated))

        guard let system = try Self.languageSystem(scripts: scripts, script: script, language: language) else { return nil }
        let indices = try Self.lookupIndices(system: system, features: features, feature: feature)
        guard let indices else { return nil }

        var result = Pair()
        let short = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS lookup list too small")
        let lookupCount: UInt16 = try lookups.integer(at: 0, or: short)
        for index in indices {
            guard index < lookupCount else { throw .invalidData("GPOS lookup index out of range") }
            let lookup = lookups.from(try lookups.u16(2 + Int(index) * 2, or: short))
            if let adjustment = try Self.apply(lookup, first: Int(first), second: Int(second)) {
                result.first.add(adjustment.first)
                result.second.add(adjustment.second)
            }
        }
        return result
    }
}

extension ISO.`14496`.`22`.GPOS {

    private static func record(in list: ISO.`14496`.`22`.Bytes, tag: ISO.`14496`.`22`.Tag) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Int? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS tag record extends beyond table")
        let count = try list.u16(0, or: truncated)
        for index in 0..<count {
            let record = list.from(2 + index * 6)
            if try record.u32(0, or: truncated) == Int(tag.value) {
                return try record.u16(4, or: truncated)
            }
        }
        return nil
    }

    private static func languageSystem(
        scripts: ISO.`14496`.`22`.Bytes,
        script: ISO.`14496`.`22`.Tag,
        language: ISO.`14496`.`22`.Tag?
    ) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> ISO.`14496`.`22`.Bytes? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS script list extends beyond table")
        var found: Int?
        for candidate in [script, .default, .latin] where found == nil {
            found = try record(in: scripts, tag: candidate)
        }
        guard let found else { return nil }
        let table = scripts.from(found)
        if let language, let offset = try record(in: table.from(2), tag: language) {
            return table.from(offset)
        }
        let fallback = try table.u16(0, or: truncated)
        return fallback == 0 ? nil : table.from(fallback)
    }

    private static func lookupIndices(
        system: ISO.`14496`.`22`.Bytes,
        features: ISO.`14496`.`22`.Bytes,
        feature: ISO.`14496`.`22`.Tag
    ) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> [UInt16]? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS feature list extends beyond table")
        let featureCount: UInt16 = try features.integer(at: 0, or: truncated)
        let required: UInt16 = try system.integer(at: 2, or: truncated)
        let count = try system.u16(4, or: truncated)
        var candidates = try (0..<count).map { index throws(ISO.`14496`.`22`.FontFile.ParsingError) -> UInt16 in
            try system.integer(at: 6 + index * 2, or: truncated)
        }
        if required != 0xFFFF {
            candidates.append(required)
        }

        var indices: Set<UInt16> = []
        var present = false
        for candidate in candidates {
            guard candidate < featureCount else { throw .invalidData("GPOS feature index out of range") }
            let record = features.from(2 + Int(candidate) * 6)
            guard try record.u32(0, or: truncated) == Int(feature.value) else { continue }
            present = true
            let table = features.from(try record.u16(4, or: truncated))
            let lookupCount = try table.u16(2, or: truncated)
            for entry in 0..<lookupCount {
                indices.insert(try table.integer(at: 4 + entry * 2, or: truncated))
            }
        }
        return present ? indices.sorted() : nil
    }

    private static func apply(_ lookup: ISO.`14496`.`22`.Bytes, first: Int, second: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Pair? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS lookup extends beyond table")
        let type = try lookup.u16(0, or: truncated)
        guard type == 2 || type == 9 else { return nil }
        let count = try lookup.u16(4, or: truncated)
        for entry in 0..<count {
            var subtable = lookup.from(try lookup.u16(6 + entry * 2, or: truncated))
            if type == 9 {
                guard try subtable.u16(0, or: truncated) == 1 else { throw .unsupportedFormat("GPOS extension format other than 1") }
                guard try subtable.u16(2, or: truncated) == 2 else { continue }
                subtable = subtable.from(try subtable.u32(4, or: truncated))
            }
            if let pair = try adjustment(subtable, first: first, second: second) {
                return pair
            }
        }
        return nil
    }

    private static func adjustment(_ subtable: ISO.`14496`.`22`.Bytes, first: Int, second: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Pair? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS pair adjustment extends beyond table")
        let format = try subtable.u16(0, or: truncated)
        guard format == 1 || format == 2 else { throw .unsupportedFormat("GPOS pair adjustment format \(format)") }
        let coverage = subtable.from(try subtable.u16(2, or: truncated))
        guard let covered = try coverageIndex(coverage, glyph: first) else { return nil }
        let format1 = try subtable.u16(4, or: truncated)
        let format2 = try subtable.u16(6, or: truncated)
        let size = Value.size(format: format1) + Value.size(format: format2)

        if format == 1 {
            let setCount = try subtable.u16(8, or: truncated)
            guard covered >= 0, covered < setCount else { throw .invalidData("GPOS pair set index out of range") }
            let set = subtable.from(try subtable.u16(10 + covered * 2, or: truncated))
            let count: UInt16 = try set.integer(at: 0, or: truncated)
            let match = try set.from(2).search(second, count: count, size: 2 + size) { record throws(ISO.`14496`.`22`.FontFile.ParsingError) in
                let glyph = try record.u16(0, or: truncated)
                return (glyph, glyph)
            }
            guard let match else { return nil }
            return try values(match.record.from(2), format1, format2)
        }

        let class1 = try classValue(subtable.from(try subtable.u16(8, or: truncated)), glyph: first)
        let class2 = try classValue(subtable.from(try subtable.u16(10, or: truncated)), glyph: second)
        let count1: UInt16 = try subtable.integer(at: 12, or: truncated)
        let count2: UInt16 = try subtable.integer(at: 14, or: truncated)
        guard class1 < count1, class2 < count2 else { return nil }
        return try values(subtable.from(16 + (Int(class1) * Int(count2) + Int(class2)) * size), format1, format2)
    }

    private static func values(_ record: ISO.`14496`.`22`.Bytes, _ format1: Int, _ format2: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Pair {
        var record = record
        let first = try Value(&record, format: format1)
        return Pair(first: first, second: try Value(&record, format: format2))
    }

    private static func coverageIndex(_ table: ISO.`14496`.`22`.Bytes, glyph: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> Int? {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS coverage extends beyond table")
        let format = try table.u16(0, or: truncated)
        let count: UInt16 = try table.integer(at: 2, or: truncated)
        switch format {
        case 1:
            return try table.from(4).search(glyph, count: count, size: 2) { record throws(ISO.`14496`.`22`.FontFile.ParsingError) in
                let candidate = try record.u16(0, or: truncated)
                return (candidate, candidate)
            }?.index

        case 2:
            guard let record = try range(of: glyph, in: table.from(4), count: count, or: truncated) else { return nil }
            return (try record.u16(4, or: truncated)) + glyph - (try record.u16(0, or: truncated))

        default:
            throw .unsupportedFormat("GPOS coverage format \(format)")
        }
    }

    private static func classValue(_ table: ISO.`14496`.`22`.Bytes, glyph: Int) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> UInt16 {
        let truncated = ISO.`14496`.`22`.FontFile.ParsingError.invalidData("GPOS class definition extends beyond table")
        let format = try table.u16(0, or: truncated)
        switch format {
        case 1:
            let start = try table.u16(2, or: truncated)
            let count = try table.u16(4, or: truncated)
            guard glyph >= start, glyph - start < count else { return 0 }
            return try table.integer(at: 6 + (glyph - start) * 2, or: truncated)

        case 2:
            let count: UInt16 = try table.integer(at: 2, or: truncated)
            return try range(of: glyph, in: table.from(4), count: count, or: truncated)?.integer(at: 4, or: truncated) ?? 0

        default:
            throw .unsupportedFormat("GPOS class definition format \(format)")
        }
    }

    private static func range(
        of glyph: Int,
        in records: ISO.`14496`.`22`.Bytes,
        count: UInt16,
        or truncated: ISO.`14496`.`22`.FontFile.ParsingError
    ) throws(ISO.`14496`.`22`.FontFile.ParsingError) -> ISO.`14496`.`22`.Bytes? {
        try records.search(glyph, count: count, size: 6) { record throws(ISO.`14496`.`22`.FontFile.ParsingError) in
            (try record.u16(0, or: truncated), try record.u16(2, or: truncated))
        }?.record
    }
}
