internal import Byte

extension ISO.`14496`.`22`.GlyfTable {

    func glyph(
        _ glyphIndex: UInt16,
        loca: ISO.`14496`.`22`.LocaTable,
        hmtx: ISO.`14496`.`22`.HmtxTable,
        ancestors: [UInt16],
        work: inout ISO.`14496`.`22`.Outline.Work
    ) throws(ISO.`14496`.`22`.Outline.Error) -> ISO.`14496`.`22`.Outline.Glyph {
        guard let range = loca.glyphRange(for: glyphIndex) else { throw .glyph(glyphIndex) }
        guard ancestors.count < ISO.`14496`.`22`.Outline.nestingLimit, !ancestors.contains(glyphIndex) else { throw .nesting }
        try work.spend()
        let start = Int(range.start)
        let end = Int(range.end)
        guard let bytes = ISO.`14496`.`22`.Bytes(data).part(at: start, count: end - start) else { throw .malformed }
        guard !bytes.isEmpty else { return .init(contours: [], origin: 0) }

        guard bytes.count >= 10 else { throw .malformed }
        let contourCount = try bytes.i16(0, or: ISO.`14496`.`22`.Outline.Error.malformed)
        let minimum = try bytes.i16(2, or: ISO.`14496`.`22`.Outline.Error.malformed)
        let origin = Double(minimum) - Double(hmtx.leftSideBearing(for: glyphIndex))
        guard contourCount < 0 else {
            let contours = try simple(bytes.from(10), contourCount: contourCount)
            try work.spend(contours.reduce(0) { $0 + $1.count })
            return .init(contours: contours, origin: origin)
        }
        return try composite(bytes.from(10), origin: origin, loca: loca, hmtx: hmtx, ancestors: ancestors + [glyphIndex], work: &work)
    }
}

extension ISO.`14496`.`22`.GlyfTable {

    private func simple(
        _ bytes: ISO.`14496`.`22`.Bytes,
        contourCount: Int
    ) throws(ISO.`14496`.`22`.Outline.Error) -> [[ISO.`14496`.`22`.Outline.Point]] {
        var rest = bytes
        var ends: [UInt16] = []
        ends.reserveCapacity(contourCount)
        for _ in 0..<contourCount {
            let last: UInt16 = try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed)
            guard ends.last.map({ last > $0 }) ?? true else { throw .malformed }
            ends.append(last)
        }
        guard let last = ends.last else { return [] }
        try rest.skip(Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt16), or: ISO.`14496`.`22`.Outline.Error.malformed)

        let pointCount = Int(last) + 1
        var flags: [UInt8] = []
        flags.reserveCapacity(pointCount)
        while flags.count < pointCount {
            let flag: UInt8 = try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed)
            let repeats: UInt8 = flag & 0x08 != 0 ? try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) : 0
            guard Int(repeats) < pointCount - flags.count else { throw .malformed }
            for _ in 0...repeats {
                flags.append(flag)
            }
        }

        let xs = try coordinates(&rest, flags: flags, short: 0x02, same: 0x10)
        let ys = try coordinates(&rest, flags: flags, short: 0x04, same: 0x20)

        var contours: [[ISO.`14496`.`22`.Outline.Point]] = []
        contours.reserveCapacity(contourCount)
        var points = zip(flags, zip(xs, ys)).makeIterator()
        var start: UInt32 = 0
        for last in ends {
            var contour: [ISO.`14496`.`22`.Outline.Point] = []
            contour.reserveCapacity(Int(last) + 1 - Int(start))
            for _ in stride(from: Int(start), through: Int(last), by: 1) {
                if let (flag, (x, y)) = points.next() {
                    contour.append(.init(x: x, y: y, isOnCurve: flag & 0x01 != 0))
                }
            }
            contours.append(contour)
            start = UInt32(last) + 1
        }
        return contours
    }

    private func coordinates(
        _ rest: inout ISO.`14496`.`22`.Bytes,
        flags: [UInt8],
        short: UInt8,
        same: UInt8
    ) throws(ISO.`14496`.`22`.Outline.Error) -> [Double] {
        var values: [Double] = []
        values.reserveCapacity(flags.count)
        var value = 0.0
        for flag in flags {
            if flag & short != 0 {
                let delta = Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8)
                value += flag & same != 0 ? delta : -delta
            } else if flag & same == 0 {
                value += Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int16)
            }
            values.append(value)
        }
        return values
    }

    private func composite(
        _ bytes: ISO.`14496`.`22`.Bytes,
        origin: Double,
        loca: ISO.`14496`.`22`.LocaTable,
        hmtx: ISO.`14496`.`22`.HmtxTable,
        ancestors: [UInt16],
        work: inout ISO.`14496`.`22`.Outline.Work
    ) throws(ISO.`14496`.`22`.Outline.Error) -> ISO.`14496`.`22`.Outline.Glyph {
        var assembled: [[ISO.`14496`.`22`.Outline.Point]] = []
        var origin = origin
        var rest = bytes
        var more = true
        while more {
            let flags: UInt16 = try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed)
            let component: UInt16 = try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed)
            more = flags & 0x0020 != 0

            let offsets = flags & 0x0002 != 0
            var dx = 0.0
            var dy = 0.0
            var anchor: UInt16 = 0
            var attached: UInt16 = 0
            switch (flags & 0x0001 != 0, offsets) {
            case (true, true):
                dx = Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int16)
                dy = Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int16)

            case (true, false):
                anchor = try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed)
                attached = try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed)

            case (false, true):
                dx = Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int8)
                dy = Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int8)

            case (false, false):
                anchor = UInt16(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8)
                attached = UInt16(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8)
            }

            var xx = 1.0
            var yx = 0.0
            var xy = 0.0
            var yy = 1.0
            if flags & 0x0008 != 0 {
                xx = try factor(&rest)
                yy = xx
            } else if flags & 0x0040 != 0 {
                xx = try factor(&rest)
                yy = try factor(&rest)
            } else if flags & 0x0080 != 0 {
                xx = try factor(&rest)
                yx = try factor(&rest)
                xy = try factor(&rest)
                yy = try factor(&rest)
            }

            let child = try glyph(component, loca: loca, hmtx: hmtx, ancestors: ancestors, work: &work)
            var part = child.contours
            if flags & 0x00C8 != 0 {
                part = part.map { contour in
                    contour.map { point in
                        let x: Double = xx * point.x + xy * point.y
                        let y: Double = yx * point.x + yy * point.y
                        return ISO.`14496`.`22`.Outline.Point(x: x, y: y, isOnCurve: point.isOnCurve)
                    }
                }
            }

            if !offsets {
                guard let target = assembled.joined().dropFirst(Int(anchor)).first, let source = part.joined().dropFirst(Int(attached)).first else {
                    throw .malformed
                }
                dx = target.x - source.x
                dy = target.y - source.y
            } else if flags & 0x0800 != 0 && flags & 0x1000 == 0 {
                dx *= (xx * xx + xy * xy).squareRoot()
                dy *= (yy * yy + yx * yx).squareRoot()
            }
            if dx != 0 || dy != 0 {
                part = part.map { contour in
                    contour.map { ISO.`14496`.`22`.Outline.Point(x: $0.x + dx, y: $0.y + dy, isOnCurve: $0.isOnCurve) }
                }
            }
            assembled.append(contentsOf: part)
            if flags & 0x0200 != 0 {
                origin = child.origin
            }
        }
        return .init(contours: assembled, origin: origin)
    }

    private func factor(_ rest: inout ISO.`14496`.`22`.Bytes) throws(ISO.`14496`.`22`.Outline.Error) -> Double {
        Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int16) / 16384
    }
}
