internal import Geometry

extension ISO.`14496`.`22`.CFF {

    struct Charstring {

        let version: Version

        let global: Index

        let local: Index?

        let variations: Variations?

        let variationIndex: Int

        var scalars: [Double]?

        var stack: [Double] = []

        var taken: UInt16 = 0

        var transient = InlineArray<32, Double>(repeating: 0)

        var x = 0.0

        var y = 0.0

        var stems: UInt8 = 0

        var hasWidth = false

        var ended = false

        var work = ISO.`14496`.`22`.Outline.Work()

        var subpaths: [Geometry<Double, ISO.`14496`.`22`.Unit>.Path.Subpath] = []

        var open: Geometry<Double, ISO.`14496`.`22`.Unit>.Path.Subpath?
    }
}

extension ISO.`14496`.`22`.CFF.Charstring {

    static let depthLimit = 10

    static let stemLimit = 96

    mutating func outline(_ code: ISO.`14496`.`22`.Bytes) throws(ISO.`14496`.`22`.Outline.Error) -> [Geometry<Double, ISO.`14496`.`22`.Unit>.Path.Subpath] {
        switch version {
        case .one:
            try run(code, depth: 0)
            guard ended else { throw .malformed }

        case .two:
            hasWidth = true
            try run(code, depth: 0)
            close()
        }
        return subpaths
    }

    private mutating func run(_ code: ISO.`14496`.`22`.Bytes, depth: Int) throws(ISO.`14496`.`22`.Outline.Error) {
        var rest = code
        while !rest.isEmpty, !ended {
            try work.spend()
            let first = Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8)
            switch first {
            case 28:
                try push(Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int16))

            case 32...246:
                try push(Double(first - 139))

            case 247...250:
                try push(Double((first - 247) * 256 + Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8) + 108))

            case 251...254:
                try push(Double(-(first - 251) * 256 - Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8) - 108))

            case 255:
                try push(Double(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as Int32) / 65536)

            case 10, 29:
                guard let index = first == 10 ? local : global else { throw .malformed }
                guard let number = Int32(exactly: try pop()) else { throw .stack }
                guard depth < Self.depthLimit else { throw .nesting }
                try run(try index.object(Int(number) + index.bias), depth: depth + 1)

            case 11 where version == .one:
                return

            case 15 where version == .two:
                try select()

            case 16 where version == .two:
                try blend()

            case 19, 20:
                try stem()
                clear()
                try rest.skip((Int(stems) + 7) / 8, or: ISO.`14496`.`22`.Outline.Error.malformed)

            case 12:
                try escape(Int(try rest.next(or: ISO.`14496`.`22`.Outline.Error.malformed) as UInt8))

            default:
                try operate(first)
            }
        }
    }
}

extension ISO.`14496`.`22`.CFF.Charstring {

    private mutating func push(_ value: Double) throws(ISO.`14496`.`22`.Outline.Error) {
        guard stack.count < version.stackLimit else { throw .stack }
        stack.append(value)
    }

    private mutating func pop() throws(ISO.`14496`.`22`.Outline.Error) -> Double {
        guard let value = stack.popLast() else { throw .stack }
        return value
    }

    private mutating func select() throws(ISO.`14496`.`22`.Outline.Error) {
        guard let variations, scalars == nil else { throw .malformed }
        guard let index = Int(exactly: try pop()), stack.isEmpty else { throw .stack }
        scalars = try variations.scalars(index, work: &work)
    }

    private mutating func blend() throws(ISO.`14496`.`22`.Outline.Error) {
        guard let variations else { throw .malformed }
        let scalars = if let known = self.scalars { known } else { try variations.scalars(variationIndex, work: &work) }
        self.scalars = scalars
        guard let count = Int(exactly: try pop()), count >= 0, count <= stack.count / (scalars.count + 1) else { throw .stack }
        try work.spend(count * scalars.count)
        let values = stack.count - count * (scalars.count + 1)
        let deltas = values + count
        for value in 0..<count {
            for (region, scalar) in scalars.enumerated() {
                stack[values + value] += scalar * stack[deltas + value * scalars.count + region]
            }
        }
        stack.removeLast(count * scalars.count)
    }

    private mutating func takeWidth(_ isPresent: Bool) throws(ISO.`14496`.`22`.Outline.Error) {
        if !hasWidth, isPresent {
            _ = try take()
        }
        hasWidth = true
    }

    private mutating func stem() throws(ISO.`14496`.`22`.Outline.Error) {
        try takeWidth(stack.count % 2 == 1)
        guard let count = UInt8(exactly: Int(stems) + remaining / 2), count <= Self.stemLimit else { throw .malformed }
        stems = count
    }

    private mutating func close() {
        guard var subpath = open else { return }
        open = nil
        let current = ISO.`14496`.`22`.Outline.point(x, y)
        if current != subpath.start {
            subpath.segments.append(.line(.init(start: current, end: subpath.start)))
        }
        subpaths.append(subpath)
    }

    private mutating func move(_ dx: Double, _ dy: Double) {
        close()
        x += dx
        y += dy
    }

    private mutating func begin() {
        guard open == nil else { return }
        open = .init(start: ISO.`14496`.`22`.Outline.point(x, y), segments: [], isClosed: true)
    }

    private mutating func line(_ dx: Double, _ dy: Double) {
        begin()
        let start = ISO.`14496`.`22`.Outline.point(x, y)
        x += dx
        y += dy
        open?.segments.append(.line(.init(start: start, end: ISO.`14496`.`22`.Outline.point(x, y))))
    }

    private mutating func curve(_ dx1: Double, _ dy1: Double, _ dx2: Double, _ dy2: Double, _ dx3: Double, _ dy3: Double) {
        begin()
        let start = ISO.`14496`.`22`.Outline.point(x, y)
        let control1 = ISO.`14496`.`22`.Outline.point(x + dx1, y + dy1)
        let control2 = ISO.`14496`.`22`.Outline.point(x + dx1 + dx2, y + dy1 + dy2)
        x += dx1 + dx2 + dx3
        y += dy1 + dy2 + dy3
        open?.segments.append(.bezier(.cubic(from: start, control1: control1, control2: control2, to: ISO.`14496`.`22`.Outline.point(x, y))))
    }

    private var remaining: Int { stack.count - Int(taken) }

    private mutating func take() throws(ISO.`14496`.`22`.Outline.Error) -> Double {
        guard Int(taken) < stack.count else { throw .stack }
        let value = stack[Int(taken)]
        taken &+= 1
        return value
    }

    private mutating func clear() {
        stack.removeAll(keepingCapacity: true)
        taken = 0
    }

    private mutating func line() throws(ISO.`14496`.`22`.Outline.Error) {
        let dx = try take()
        line(dx, try take())
    }

    private mutating func curve() throws(ISO.`14496`.`22`.Outline.Error) {
        let dx1 = try take()
        let dy1 = try take()
        let dx2 = try take()
        let dy2 = try take()
        let dx3 = try take()
        curve(dx1, dy1, dx2, dy2, dx3, try take())
    }

    private mutating func operate(_ code: Int) throws(ISO.`14496`.`22`.Outline.Error) {
        switch code {
        case 1, 3, 18, 23:
            try stem()

        case 21:
            try takeWidth(stack.count > 2)
            let dx = try take()
            move(dx, try take())
            guard remaining == 0 else { throw .stack }

        case 22:
            try takeWidth(stack.count > 1)
            move(try take(), 0)
            guard remaining == 0 else { throw .stack }

        case 4:
            try takeWidth(stack.count > 1)
            move(0, try take())
            guard remaining == 0 else { throw .stack }

        case 14 where version == .one:
            try takeWidth(stack.count % 2 == 1)
            guard remaining == 0 else { throw remaining == 4 ? .unsupported(.accent) : .stack }
            close()
            ended = true

        case 5:
            repeat {
                try line()
            } while remaining > 0

        case 6, 7:
            guard !stack.isEmpty else { throw .stack }
            for (index, value) in stack.enumerated() {
                if (index % 2 == 0) == (code == 6) {
                    line(value, 0)
                } else {
                    line(0, value)
                }
            }

        case 8:
            repeat {
                try curve()
            } while remaining > 0

        case 24:
            repeat {
                try curve()
            } while remaining > 2
            try line()

        case 25:
            repeat {
                try line()
            } while remaining > 6
            try curve()

        case 26, 27:
            var extra = stack.count % 4 == 1 ? try take() : 0
            repeat {
                let a = try take()
                let b = try take()
                let c = try take()
                let d = try take()
                if code == 26 {
                    curve(extra, a, b, c, 0, d)
                } else {
                    curve(a, extra, b, c, d, 0)
                }
                extra = 0
            } while remaining > 0

        case 30, 31:
            var horizontal = code == 31
            repeat {
                let a = try take()
                let b = try take()
                let c = try take()
                let d = try take()
                let last = remaining == 1 ? try take() : 0
                if horizontal {
                    curve(a, 0, b, c, last, d)
                } else {
                    curve(0, a, b, c, d, last)
                }
                horizontal = !horizontal
            } while remaining > 0

        default:
            throw .malformed
        }
        clear()
    }

    private mutating func escape(_ code: Int) throws(ISO.`14496`.`22`.Outline.Error) {
        guard version == .one || (34...37).contains(code) else { throw .malformed }
        switch code {
        case 0:
            clear()

        case 34, 35, 36, 37:
            try flex(code)
            guard remaining == 0 else { throw .stack }
            clear()

        case 3:
            let b = try pop()
            let a = try pop()
            stack.append(a != 0 && b != 0 ? 1 : 0)

        case 4:
            let b = try pop()
            let a = try pop()
            stack.append(a != 0 || b != 0 ? 1 : 0)

        case 5:
            stack.append(try pop() == 0 ? 1 : 0)

        case 9:
            stack.append(try pop().magnitude)

        case 10:
            let b = try pop()
            stack.append(try pop() + b)

        case 11:
            let b = try pop()
            stack.append(try pop() - b)

        case 12:
            let b = try pop()
            stack.append(try pop() / b)

        case 14:
            stack.append(-(try pop()))

        case 15:
            let b = try pop()
            stack.append(try pop() == b ? 1 : 0)

        case 18:
            _ = try pop()

        case 20:
            guard let index = Int(exactly: try pop()), index >= 0, index < 32 else { throw .stack }
            transient[index] = try pop()

        case 21:
            guard let index = Int(exactly: try pop()), index >= 0, index < 32 else { throw .stack }
            stack.append(transient[index])

        case 22:
            let second = try pop()
            let first = try pop()
            let otherwise = try pop()
            let value = try pop()
            stack.append(first <= second ? value : otherwise)

        case 23:
            throw .unsupported(.random)

        case 24:
            let b = try pop()
            stack.append(try pop() * b)

        case 26:
            stack.append((try pop()).squareRoot())

        case 27:
            let value = try pop()
            stack.append(value)
            try push(value)

        case 28:
            let b = try pop()
            let a = try pop()
            stack.append(b)
            stack.append(a)

        case 29:
            guard let index = Int(exactly: try pop()) else { throw .stack }
            guard let value = stack.dropLast(max(index, 0)).last else { throw .stack }
            stack.append(value)

        case 30:
            guard let shift = Int(exactly: try pop()), let size = Int(exactly: try pop()), size >= 0, size <= stack.count else {
                throw .stack
            }
            guard size > 0 else { return }
            let group = stack.suffix(size)
            let turned = shift % size
            if turned >= 0 {
                stack = stack.dropLast(size) + group.suffix(turned) + group.dropLast(turned)
            } else {
                stack = stack.dropLast(size) + group.dropFirst(-turned) + group.prefix(-turned)
            }

        default:
            throw .malformed
        }
    }

    private mutating func flex(_ code: Int) throws(ISO.`14496`.`22`.Outline.Error) {
        let dx1 = try take()
        let dy1 = code == 34 ? 0 : try take()
        let dx2 = try take()
        let dy2 = try take()
        let dx3 = try take()
        let dy3 = code == 35 || code == 37 ? try take() : 0
        let dx4 = try take()
        let dy4 = code == 35 || code == 37 ? try take() : 0
        let dx5 = try take()
        let dy5 = code == 34 ? -dy2 : try take()
        let last = try take()
        curve(dx1, dy1, dx2, dy2, dx3, dy3)
        switch code {
        case 34:
            curve(dx4, dy4, dx5, dy5, last, 0)

        case 35:
            curve(dx4, dy4, dx5, dy5, last, try take())
            _ = try take()

        case 36:
            curve(dx4, dy4, dx5, dy5, last, -(dy1 + dy2 + dy5))

        default:
            let dx = dx1 + dx2 + dx3 + dx4 + dx5
            let dy = dy1 + dy2 + dy3 + dy4 + dy5
            if dx.magnitude > dy.magnitude {
                curve(dx4, dy4, dx5, dy5, last, -dy)
            } else {
                curve(dx4, dy4, dx5, dy5, -dx, last)
            }
        }
    }
}
