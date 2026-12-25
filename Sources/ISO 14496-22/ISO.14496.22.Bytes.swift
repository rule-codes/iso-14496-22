internal import Binary
internal import Byte
internal import Cardinal
internal import Ordinal
internal import Span

extension ISO.`14496`.`22` {

    struct Bytes {

        let storage: [Byte]

        init(_ storage: [Byte]) {
            self.storage = storage
        }
    }
}

extension ISO.`14496`.`22`.Bytes {

    func has(_ length: Int, at offset: Int) -> Bool {
        offset >= 0 && length >= 0 && offset <= storage.count && length <= storage.count - offset
    }

    func u8<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try read(UInt8.self, at: offset, or: error))
    }

    func i8<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try read(Int8.self, at: offset, or: error))
    }

    func u16<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try read(UInt16.self, at: offset, or: error))
    }

    func i16<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try read(Int16.self, at: offset, or: error))
    }

    func u32<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try read(UInt32.self, at: offset, or: error))
    }

    func i32<E: Swift::Error>(_ offset: Int, or error: E) throws(E) -> Int {
        Int(try read(Int32.self, at: offset, or: error))
    }

    func unsigned<E: Swift::Error>(_ offset: Int, size: Int, or error: E) throws(E) -> Int {
        guard has(size, at: offset) else { throw error }
        return Int(try read(UInt32.self, at: offset, size: size, or: error))
    }

    func integer<T: FixedWidthInteger>(at offset: Int) -> T {
        do throws(Malformed) {
            return try read(T.self, at: offset, or: Malformed())
        } catch {
            preconditionFailure("the integer lies outside the bytes")
        }
    }

    private struct Malformed: Swift::Error {}

    private func read<T: FixedWidthInteger, E: Swift::Error>(
        _: T.Type,
        at offset: Int,
        size: Int = T.bitWidth / 8,
        or failure: E
    ) throws(E) -> T {
        guard offset >= 0, size >= 0 else { throw failure }
        do throws(Binary.Reader<Swift.Span<Byte>>.Error) {
            var reader = try Binary.Reader(storage: storage.span, index: Ordinal(UInt(offset)))
            return try reader.integer(T.self, byteCount: Cardinal(UInt(size)), endianness: .big)
        } catch {
            throw failure
        }
    }
}
