internal import Binary
internal import Byte
internal import Span

extension ISO.`14496`.`22` {

    struct Bytes {

        private let base: [Byte]

        private var start: Int

        private let end: Int
    }
}

extension ISO.`14496`.`22`.Bytes {

    init(_ base: [Byte]) {
        self.init(base: base, start: 0, end: base.count)
    }

    private var range: Range<Int> { start..<end }

    var storage: ArraySlice<Byte> { base[range] }

    var count: Int { end &- start }

    var isEmpty: Bool { start == end }

    func from(_ offset: Int) -> Self {
        Self(base: base, start: offset >= 0 && offset < count ? start &+ offset : end, end: end)
    }

    func prefix(_ size: Int) -> Self {
        part(at: 0, count: size) ?? self
    }

    func part(at offset: Int, count size: Int) -> Self? {
        guard offset >= 0, size >= 0, offset <= count, size <= count - offset else { return nil }
        return Self(base: base, start: start &+ offset, end: start &+ offset &+ size)
    }

    func integer<T: FixedWidthInteger, E: Swift::Error>(at offset: Int, or failure: E) throws(E) -> T {
        guard let part = part(at: offset, count: T.bitWidth / 8), let value = T(part.base.span.extracting(part.range), endianness: .big) else {
            throw failure
        }
        return value
    }

    func u8<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try integer(at: offset, or: error) as UInt8)
    }

    func u16<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try integer(at: offset, or: error) as UInt16)
    }

    func i16<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try integer(at: offset, or: error) as Int16)
    }

    func u32<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try integer(at: offset, or: error) as UInt32)
    }

    func size<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        guard let size = Int(exactly: try integer(at: offset, or: error) as UInt32) else { throw error }
        return size
    }
}

extension ISO.`14496`.`22`.Bytes {

    mutating func next<T: FixedWidthInteger, E: Swift::Error>(or error: E) throws(E) -> T {
        let value: T = try integer(at: 0, or: error)
        start &+= T.bitWidth / 8
        return value
    }

    mutating func skip<E: Swift::Error>(_ count: Int, or error: E) throws(E) {
        guard count <= self.count else { throw error }
        self = from(count)
    }
}

extension ISO.`14496`.`22`.Bytes {

    func search<E: Swift::Error>(
        _ key: Int,
        count: UInt16,
        size: Int,
        bounds: (Self) throws(E) -> (first: Int, last: Int)
    ) throws(E) -> (index: Int, record: Self)? {
        var low = 0
        var high = Int(count)
        while low < high {
            let middle = (low &+ high) / 2
            let record = from(middle &* size)
            let (first, last) = try bounds(record)
            if key < first {
                high = middle
            } else if key > last {
                low = middle &+ 1
            } else {
                return (middle, record)
            }
        }
        return nil
    }
}
