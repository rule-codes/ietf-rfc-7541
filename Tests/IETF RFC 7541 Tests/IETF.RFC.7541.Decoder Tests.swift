import Byte
import IETF_RFC_7541
import Testing

@Suite
struct `IETF.RFC.7541.Decoder Tests` {

    @Test(arguments: [
        ("80", HPACK.Error.index(0)),
        ("be", .index(62)),
        ("7e00", .index(62)),
        ("40", .truncated),
        ("400161", .truncated),
        ("00 05 6162", .string(length: 5, left: 2)),
        ("00 81 1f 81 ff", .padding),
        ("00 81 18 00", .padding),
        ("00 84 ffffffff 00", .endOfString),
        ("3fe21f", .capacity(4_097)),
        ("3f", .truncated),
        ("3f80", .truncated),
        ("3f8080808080 00", .integer),
        ("3fffffffff0f", .integer),
        ("3f e0ffffff07", .capacity(2_147_483_647)),
        ("3f e1ffffff07", .integer),
        ("3f ffffffff7f", .integer),
        ("00 7f 80ffffff07", .string(length: 2_147_483_647, left: 0)),
        ("82 20", .lateSizeUpdate),
    ])
    func `a block that section 5 or 6 forbids is refused`(hex: String, error: HPACK.Error) {
        var decoder = HPACK.Decoder()
        #expect(throws: error) { try decoder.decode([Byte](hex: hex)) }
        #expect(!error.keepsTable)
    }

    @Test
    func `padding of up to seven ones ends a coded string`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        let fields = try decoder.decode([Byte](hex: "00 81 1f 81 27"))
        #expect(fields == [HPACK.Field(text: "a", "c", .without)])
    }

    @Test
    func `a list above the limit is refused and the table still follows`() throws(HPACK.Error) {
        var encoder = HPACK.Encoder()
        var decoder = HPACK.Decoder(listLimit: 80)
        let fields = [HPACK.Field(text: "a", "1"), HPACK.Field(text: "b", "2"), HPACK.Field(text: "c", "3")]
        let block = encoder.encode(fields)
        #expect(throws: HPACK.Error.listSize) { try decoder.decode(block) }
        #expect(HPACK.Error.listSize.keepsTable)
        #expect(decoder.table == encoder.table)
        #expect(try decoder.decode(encoder.encode([fields[0]])) == [fields[0]])
    }

    @Test
    func `a list of exactly the limit is taken`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder(listLimit: 42)
        #expect(try decoder.decode([Byte](hex: "82")).count == 1)
    }

    @Test
    func `repeated references to one large entry count against the limit`() {
        var encoder = HPACK.Encoder()
        var decoder = HPACK.Decoder(listLimit: 10_000)
        let large = HPACK.Field(text: "a", String(repeating: "x", count: 4_000))
        let block = encoder.encode([large]) + [Byte](repeating: Byte(bitPattern: 0xBE), count: 100_000)
        #expect(throws: HPACK.Error.listSize) { try decoder.decode(block) }
    }

    @Test
    func `a lowered limit has to be acknowledged by a size update`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        decoder.resize(limit: 100)
        #expect(throws: HPACK.Error.missingSizeUpdate) { try decoder.decode([Byte](hex: "82")) }
        #expect(try decoder.decode([Byte](hex: "3f45 82")).count == 1)
        #expect(decoder.table.capacity == 100)
    }

    @Test
    func `the smallest limit since the last block has to be signalled`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        decoder.resize(limit: 0)
        decoder.resize(limit: 4_096)
        #expect(throws: HPACK.Error.missingSizeUpdate) { try decoder.decode([Byte](hex: "3fe11f 82")) }
        #expect(try decoder.decode([Byte](hex: "20 3fe11f 82")).count == 1)
        #expect(decoder.table.capacity == 4_096)
    }

    @Test
    func `the last fixed entry and the first and last of the dynamic table have their own index`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        let fields = try decoder.decode([Byte](hex: "4001 61 01 31 4001 62 01 32 bd be bf"))
        #expect(
            fields.suffix(3) == [
                HPACK.Field(text: "www-authenticate", ""), HPACK.Field(text: "b", "2"), HPACK.Field(text: "a", "1"),
            ]
        )
        #expect(throws: HPACK.Error.index(64)) { try decoder.decode([Byte](hex: "c0")) }
    }

    @Test
    func `an entry of exactly the capacity is kept alone`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder(limit: 34)
        _ = try decoder.decode([Byte](hex: "4001 61 01 31 4001 62 01 32"))
        #expect(decoder.table.fields == [HPACK.Field(text: "b", "2")])
        #expect(decoder.table.size == 34)
    }
}
