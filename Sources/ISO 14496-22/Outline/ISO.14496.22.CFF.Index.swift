extension ISO.`14496`.`22`.CFF {

    struct Index {

        let count: Int

        let offsetSize: UInt8

        let offsets: ISO.`14496`.`22`.Bytes

        let objects: ISO.`14496`.`22`.Bytes

        let rest: ISO.`14496`.`22`.Bytes
    }
}

extension ISO.`14496`.`22`.CFF.Index {

    init(_ bytes: ISO.`14496`.`22`.Bytes, version: ISO.`14496`.`22`.CFF.Version) throws(ISO.`14496`.`22`.Outline.Error) {
        let count: Int
        let body: ISO.`14496`.`22`.Bytes
        switch version {
        case .one:
            count = try bytes.u16(0, or: ISO.`14496`.`22`.Outline.Error.malformed)
            body = bytes.from(2)

        case .two:
            count = try bytes.size(0, or: ISO.`14496`.`22`.Outline.Error.malformed)
            body = bytes.from(4)
        }
        guard count > 0 else {
            self.init(count: 0, offsetSize: 1, offsets: body, objects: body, rest: body)
            return
        }
        guard count < body.count else { throw .malformed }
        let offsetSize = try body.integer(at: 0, or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8
        guard (1...4).contains(offsetSize) else { throw .malformed }
        let offsets = body.from(1)
        let end = try Self.offset(count, size: offsetSize, in: offsets)
        let objects = offsets.from((count + 1) * Int(offsetSize))
        guard let used = objects.part(at: 0, count: end) else { throw .malformed }
        self.init(count: count, offsetSize: offsetSize, offsets: offsets, objects: used, rest: objects.from(end))
    }

    func object(_ index: Int) throws(ISO.`14496`.`22`.Outline.Error) -> ISO.`14496`.`22`.Bytes {
        guard index >= 0, index < count else { throw .malformed }
        let start = try Self.offset(index, size: offsetSize, in: offsets)
        let end = try Self.offset(index + 1, size: offsetSize, in: offsets)
        guard let object = objects.part(at: start, count: end - start) else { throw .malformed }
        return object
    }

    var bias: Int {
        count < 1240 ? 107 : count < 33900 ? 1131 : 32768
    }

    private static func offset(_ index: Int, size: UInt8, in offsets: ISO.`14496`.`22`.Bytes) throws(ISO.`14496`.`22`.Outline.Error) -> Int {
        let field = offsets.from(index * Int(size))
        var offset: UInt32 = 0
        for position in 0..<Int(size) {
            offset = offset << 8 | UInt32(try field.u8(position, or: ISO.`14496`.`22`.Outline.Error.malformed))
        }
        guard offset >= 1 else { throw .malformed }
        return Int(offset) - 1
    }
}
