import Byte
import IETF_RFC_7541
import Index
import Testing

@Suite
struct `IETF.RFC.7541.Field Tests` {

    @Test
    func `the whole field encoder writes a held field as an index also without indexing`() {
        var encoder = HPACK.Encoder(strings: .plain)
        #expect(encoder.encode([HPACK.Field(text: ":method", "GET", .without)]) == [Byte](hex: "82"))
    }

    @Test
    func `a literal is written as asked also when a table holds the field`() {
        var encoder = HPACK.Encoder(strings: .plain)
        var octets: [Byte] = []
        encoder.encode(literal: HPACK.Field(text: ":method", "GET", .without), into: &octets)
        #expect(octets == [Byte](hex: "02 03 474554"))
        octets.removeAll()
        encoder.encode(literal: HPACK.Field(text: ":method", "GET", .never), into: &octets)
        #expect(octets == [Byte](hex: "12 03 474554"))
        octets.removeAll()
        encoder.encode(literal: HPACK.Field(text: ":method", "GET"), into: &octets)
        #expect(octets == [Byte](hex: "42 03 474554"))
        #expect(encoder.table.count == 1)
    }

    @Test
    func `an index that no table holds is not written`() {
        var encoder = HPACK.Encoder()
        var octets: [Byte] = []
        #expect(throws: HPACK.Error.index(62)) { try encoder.encode(index: 62, into: &octets) }
        #expect(octets == [])
    }

    @Test
    func `the encoder appends to what the buffer holds`() {
        var encoder = HPACK.Encoder()
        var octets = [Byte](hex: "ffff")
        encoder.resize(to: 100)
        encoder.encode([HPACK.Field(text: ":method", "GET")], into: &octets)
        #expect(octets == [Byte](hex: "ffff 3f45 82"))
    }

    @Test
    func `a block is decoded one representation at a time`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        let octets = [Byte](hex: "20 3fe11f 82 84")
        var steps: [HPACK.Decoder.Step] = []
        var position = 0
        while let step = try decoder.decode(from: octets.span.extracting(droppingFirst: position)) {
            steps.append(step)
            position += Int(clamping: step.count)
        }
        try decoder.finish()
        #expect(
            steps == [
                .sizeUpdate(capacity: 0, count: 1),
                .sizeUpdate(capacity: 4_096, count: 3),
                .field(HPACK.Field(text: ":method", "GET"), count: 1),
                .field(HPACK.Field(text: ":path", "/"), count: 1),
            ]
        )
    }

    @Test
    func `a cut representation changes nothing and can be read again`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        let octets = [Byte](hex: "4001 61 01 31")
        for count in 1..<octets.count {
            #expect(throws: HPACK.Error.self) { try decoder.decode(from: octets.span.extracting(first: count)) }
        }
        #expect(decoder.table.count == 0)
        let update = [Byte](hex: "20")
        #expect(try decoder.decode(from: octets.span) == .field(HPACK.Field(text: "a", "1"), count: 5))
        #expect(throws: HPACK.Error.lateSizeUpdate) { try decoder.decode(from: update.span) }
        try decoder.finish()
        #expect(try decoder.decode(from: update.span) == .sizeUpdate(capacity: 0, count: 1))
    }

    @Test
    func `the list limit can change between blocks`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        #expect(try decoder.decode([Byte](hex: "82")).count == 1)
        decoder.resize(listLimit: 41)
        #expect(decoder.listLimit == 41)
        #expect(throws: HPACK.Error.listSize) { try decoder.decode([Byte](hex: "82")) }
        decoder.resize(listLimit: 42)
        #expect(try decoder.decode([Byte](hex: "82")).count == 1)
    }

    @Test
    func `a list over the limit shows before the block ends`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder(listLimit: 42)
        let octets = [Byte](hex: "82")
        _ = try decoder.decode(from: octets.span)
        #expect(!decoder.isOverListLimit)
        _ = try decoder.decode(from: octets.span)
        #expect(decoder.isOverListLimit)
        #expect(throws: HPACK.Error.listSize) { try decoder.finish() }
        #expect(!decoder.isOverListLimit)
    }

    @Test
    func `a string longer than what is left is told apart from a cut integer`() {
        var decoder = HPACK.Decoder()
        #expect(throws: HPACK.Error.string(length: 10, left: 1)) { try decoder.decode([Byte](hex: "40 0a 61")) }
        #expect(throws: HPACK.Error.truncated) { try decoder.decode([Byte](hex: "40 7f 80")) }
    }

    @Test
    func `more than two size updates are taken as section 6 3 allows each`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        #expect(try decoder.decode([Byte](hex: "20 20 3fe11f 82")).count == 1)
        #expect(decoder.table.capacity == 4_096)
    }

    @Test(arguments: [0, 1, 14, 15, 16, 17, 300])
    func `a text holds its octets on both sides of the inline room`(length: Int) throws(HPACK.Error) {
        let octets = (0..<length).map { Byte(bitPattern: UInt8(truncatingIfNeeded: $0)) }
        let text = HPACK.Field.Text(octets)
        #expect([Byte](text) == octets)
        #expect(text.span.count == length)
        #expect(text == HPACK.Field.Text(octets))
        #expect(text != HPACK.Field.Text(octets + [Byte](hex: "00")))
        for strings in [HPACK.Encoder.Strings.plain, .huffman] {
            var encoder = HPACK.Encoder(strings: strings)
            var decoder = HPACK.Decoder()
            let field = HPACK.Field(name: octets, value: octets)
            #expect(try decoder.decode(encoder.encode([field])) == [field])
        }
    }
}
