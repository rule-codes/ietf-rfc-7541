import Byte
import IETF_RFC_7541
import Testing

@Suite
struct `IETF.RFC.7541.Encoder Tests` {

    @Test(arguments: [HPACK.Encoder.Strings.shortest, .huffman, .plain])
    func `every octet is read back as it was written`(strings: HPACK.Encoder.Strings) throws(HPACK.Error) {
        let octets = (0...255).map { Byte(bitPattern: UInt8($0)) }
        let fields = [
            HPACK.Field(name: octets, value: octets.reversed()),
            HPACK.Field(name: [], value: []),
        ]
        var encoder = HPACK.Encoder(strings: strings)
        var decoder = HPACK.Decoder()
        #expect(try decoder.decode(encoder.encode(fields)) == fields)
        #expect(try decoder.decode(encoder.encode(fields)) == fields)
    }

    @Test(arguments: [(10, "2a"), (31, "3f00"), (1_337, "3f9a0a")] as [(Index<Byte>.Count, String)])
    func `a capacity is written as appendix C.1 writes an integer`(capacity: Index<Byte>.Count, hex: String) {
        var encoder = HPACK.Encoder()
        encoder.resize(to: capacity)
        #expect(encoder.encode([]) == [Byte](hex: hex))
    }

    @Test(arguments: [
        ("\0", "ffc7"), ("\n", "fffffff3"), (" ", "53"), ("0", "07"), ("\\", "fffe1f"),
    ])
    func `an octet is coded as appendix B says`(value: String, coded: String) {
        var encoder = HPACK.Encoder(strings: .huffman)
        let block = encoder.encode([HPACK.Field(text: "", value, .without)])
        #expect(block.dropFirst(3) == [Byte](hex: coded)[...])
    }

    @Test
    func `a field never indexed is written so even when a table holds it`() {
        var encoder = HPACK.Encoder(strings: .plain)
        #expect(encoder.encode([HPACK.Field(text: ":method", "GET", .never)]) == [Byte](hex: "12 03 474554"))
        #expect(encoder.table.fields.isEmpty)
    }

    @Test
    func `a change of capacity is signalled once before the next block`() throws(HPACK.Error) {
        var encoder = HPACK.Encoder()
        var decoder = HPACK.Decoder()
        encoder.resize(to: 1_337)
        let block = encoder.encode([HPACK.Field(text: ":method", "GET")])
        #expect(block == [Byte](hex: "3f9a0a 82"))
        #expect(try decoder.decode(block).count == 1)
        #expect(decoder.table.capacity == 1_337)
        #expect(encoder.encode([]) == [])
    }

    @Test
    func `the smallest and the last capacity are both signalled`() throws(HPACK.Error) {
        var encoder = HPACK.Encoder()
        var decoder = HPACK.Decoder()
        _ = try decoder.decode(encoder.encode([HPACK.Field(text: "a", "1")]))
        encoder.resize(to: 0)
        encoder.resize(to: 4_096)
        let block = encoder.encode([])
        #expect(block == [Byte](hex: "20 3fe11f"))
        decoder.resize(limit: 0)
        decoder.resize(limit: 4_096)
        _ = try decoder.decode(block)
        #expect(decoder.table.fields.isEmpty)
    }

    @Test
    func `an entry larger than the table empties it`() throws(HPACK.Error) {
        var encoder = HPACK.Encoder(capacity: 64)
        var decoder = HPACK.Decoder(limit: 64)
        let small = HPACK.Field(text: "a", "1")
        let large = HPACK.Field(text: "b", String(repeating: "x", count: 64))
        #expect(try decoder.decode(encoder.encode([small])) == [small])
        #expect(try decoder.decode(encoder.encode([large])) == [large])
        #expect(decoder.table.fields.isEmpty)
        #expect(encoder.table.size == 0)
    }

    @Test
    func `a name may be taken from the entry that the new one evicts`() throws(HPACK.Error) {
        var encoder = HPACK.Encoder(capacity: 64, strings: .plain)
        var decoder = HPACK.Decoder(limit: 64)
        let first = HPACK.Field(text: "custom", "1")
        let second = HPACK.Field(text: "custom", "2")
        _ = try decoder.decode(encoder.encode([first]))
        #expect(try decoder.decode(encoder.encode([second])) == [second])
        #expect(decoder.table.fields == [second])
    }

    @Test
    func `a capacity that does not change is not signalled`() {
        var encoder = HPACK.Encoder(capacity: 100)
        encoder.resize(to: 100)
        #expect(encoder.encode([]) == [])
    }
}
