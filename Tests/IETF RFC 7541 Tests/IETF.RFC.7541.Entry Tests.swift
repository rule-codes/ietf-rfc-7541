import Byte
import IETF_RFC_7541
import IETF_RFC_7541_Test_Support
import Testing

@Suite
struct `IETF.RFC.7541.Entry Tests` {

    @Test
    func `a holder's own text, entry and output keep the laws`() {
        for text in ["", "a", "a value of more than fifteen octets", "h\u{e9}"] {
            #expect(HPACK.Laws.keepsOctets(Words.self, [Byte](utf8: text)))
            #expect(HPACK.Laws.keepsOctets(HPACK.Field.Text.self, [Byte](utf8: text)))
            #expect(HPACK.Laws.appends([Byte](utf8: text), to: [Byte](utf8: "before")) { $0 })
        }
        #expect(HPACK.Laws.holdsStaticTable(Header.self))
        #expect(HPACK.Laws.holdsStaticTable(HPACK.Field.self))
        for other in Header.fixed {
            let header = Header(name: Words("ACCEPT"), value: Words(""), indexing: .incremental)
            #expect(HPACK.Laws.namesShareLength(header, other))
        }
    }

    @Test(arguments: [HPACK.Strings.shortest, .huffman, .plain])
    func `another entry is written and read as a field is`(strings: HPACK.Strings) throws(HPACK.Error) {
        let pairs = [
            (":method", "GET"), (":path", "/a/longer/path/than/fifteen"),
            ("x", String(repeating: "~", count: 300)), ("x", ""),
        ]
        let fields = pairs.map { HPACK.Field(text: $0, $1) }
        let headers = pairs.map { Header(name: Words($0), value: Words($1), indexing: .incremental) }
        var fieldEncoder = HPACK.Encoder(strings: strings)
        var headerEncoder = HPACK.Encoding<Header>(strings: strings)
        var decoder = HPACK.Decoding<Header>()
        for _ in 0..<2 {
            let block = headerEncoder.encode(headers)
            #expect(block == fieldEncoder.encode(fields))
            #expect(try decoder.decode(block) == headers)
        }
        #expect(decoder.table == headerEncoder.table)
    }

    @Test
    func `an entry says which names are the same`() {
        var encoder = HPACK.Encoding<Header>(strings: .plain)
        let block = encoder.encode([Header(name: Words("Accept"), value: Words("a"), indexing: .without)])
        #expect(block == [Byte](hex: "0f04 01 61"))
    }

    @Test
    func `a table with room set aside holds the same entries`() {
        var reserved = HPACK.Table.Dynamic(capacity: 200)
        var plain = reserved
        reserved.reserve(4)
        for number in 0..<20 {
            reserved.insert(HPACK.Field(text: "n", "\(number)"))
            plain.insert(HPACK.Field(text: "n", "\(number)"))
            #expect(reserved == plain)
        }
        reserved.reserve(40)
        #expect(reserved == plain)
        #expect(reserved.fields == plain.fields)
    }

    @Test(arguments: [0, 1, 126, 127, 254, 255, 256, 16_510, 16_511])
    func `a string of any length is written in the room that its length asks for`(length: Int) throws(HPACK.Error) {
        var encoder = HPACK.Encoder(strings: .plain)
        var decoder = HPACK.Decoder(listLimit: 100_000)
        let field = HPACK.Field(text: "a", String(repeating: "b", count: length), .without)
        #expect(try decoder.decode(encoder.encode([field])) == [field])
    }

    @Test
    func `a decoder that failed inside a block reads the next one from its start`() throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        #expect(throws: HPACK.Error.lateSizeUpdate) { try decoder.fields(of: [Byte](hex: "82 20")) }
        decoder.restart()
        #expect(try decoder.fields(of: [Byte](hex: "20 82")) == [HPACK.Field(text: ":method", "GET")])
    }

    @Test
    func `every static entry is found by its name and by its whole`() {
        let table = HPACK.Table.Dynamic()
        for field in HPACK.Table.Static.fields {
            let first = HPACK.Table.Static.fields.firstIndex { $0.name == field.name }.map { $0 + 1 }
            let match = table.match(field)
            #expect(match.map { Int(bitPattern: $0.name) } == first)
            #expect(match?.field.flatMap { table[$0] } == field)
        }
    }
}
