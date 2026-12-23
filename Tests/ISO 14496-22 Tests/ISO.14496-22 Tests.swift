import ISO_14496_22
import Testing

@Suite
struct `ISO.14496-22 Tests` {
    @Test
    func `the old path names the same type as the part under its family`() {
        #expect(ISO.`14496-22`.self == ISO.`14496`.`22`.self)
    }
}
