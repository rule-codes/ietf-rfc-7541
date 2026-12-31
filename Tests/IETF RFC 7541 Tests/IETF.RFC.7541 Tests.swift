import Byte
import IETF_RFC_7541
import Testing

@Suite
struct `IETF.RFC.7541 Tests` {

    @Test
    func `the requests of appendix C decode and encode as printed`() throws(HPACK.Error) {
        let blocks = [
            Block(
                hex: "828684410f7777772e6578616d706c652e636f6d",
                fields: [
                    HPACK.Field(text: ":method", "GET"),
                    HPACK.Field(text: ":scheme", "http"),
                    HPACK.Field(text: ":path", "/"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                ],
                table: [
                    HPACK.Field(text: ":authority", "www.example.com")
                ],
                size: 57
            ),
            Block(
                hex: "828684be58086e6f2d6361636865",
                fields: [
                    HPACK.Field(text: ":method", "GET"),
                    HPACK.Field(text: ":scheme", "http"),
                    HPACK.Field(text: ":path", "/"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                    HPACK.Field(text: "cache-control", "no-cache"),
                ],
                table: [
                    HPACK.Field(text: "cache-control", "no-cache"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                ],
                size: 110
            ),
            Block(
                hex: "828785bf400a637573746f6d2d6b65790c637573746f6d2d76616c7565",
                fields: [
                    HPACK.Field(text: ":method", "GET"),
                    HPACK.Field(text: ":scheme", "https"),
                    HPACK.Field(text: ":path", "/index.html"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                    HPACK.Field(text: "custom-key", "custom-value"),
                ],
                table: [
                    HPACK.Field(text: "custom-key", "custom-value"),
                    HPACK.Field(text: "cache-control", "no-cache"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                ],
                size: 164
            ),
        ]
        var decoder = HPACK.Decoder(limit: 4096)
        var encoder = HPACK.Encoder(capacity: 4096, strings: .plain)
        var single = HPACK.Decoder(limit: 4096)
        var writer = HPACK.Encoder(capacity: 4096, strings: .plain)
        for block in blocks {
            #expect(try decoder.decode([Byte](hex: block.hex)) == block.fields)
            #expect(decoder.table.fields == block.table)
            #expect(decoder.table.size == block.size)
            #expect(encoder.encode(block.fields) == [Byte](hex: block.hex))
            #expect(encoder.table.fields == block.table)
            #expect(encoder.table.size == block.size)
            let octets = [Byte](hex: block.hex)
            #expect(try single.fields(of: octets) == block.fields)
            #expect(single.table == decoder.table)
            var written: [Byte] = []
            for field in block.fields {
                writer.encode(field, into: &written)
            }
            #expect(written == octets)
            #expect(writer.table == encoder.table)
        }
    }

    @Test
    func `the coded requests of appendix C decode and encode as printed`() throws(HPACK.Error) {
        let blocks = [
            Block(
                hex: "828684418cf1e3c2e5f23a6ba0ab90f4ff",
                fields: [
                    HPACK.Field(text: ":method", "GET"),
                    HPACK.Field(text: ":scheme", "http"),
                    HPACK.Field(text: ":path", "/"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                ],
                table: [
                    HPACK.Field(text: ":authority", "www.example.com")
                ],
                size: 57
            ),
            Block(
                hex: "828684be5886a8eb10649cbf",
                fields: [
                    HPACK.Field(text: ":method", "GET"),
                    HPACK.Field(text: ":scheme", "http"),
                    HPACK.Field(text: ":path", "/"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                    HPACK.Field(text: "cache-control", "no-cache"),
                ],
                table: [
                    HPACK.Field(text: "cache-control", "no-cache"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                ],
                size: 110
            ),
            Block(
                hex: "828785bf408825a849e95ba97d7f8925a849e95bb8e8b4bf",
                fields: [
                    HPACK.Field(text: ":method", "GET"),
                    HPACK.Field(text: ":scheme", "https"),
                    HPACK.Field(text: ":path", "/index.html"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                    HPACK.Field(text: "custom-key", "custom-value"),
                ],
                table: [
                    HPACK.Field(text: "custom-key", "custom-value"),
                    HPACK.Field(text: "cache-control", "no-cache"),
                    HPACK.Field(text: ":authority", "www.example.com"),
                ],
                size: 164
            ),
        ]
        var decoder = HPACK.Decoder(limit: 4096)
        var encoder = HPACK.Encoder(capacity: 4096, strings: .huffman)
        var single = HPACK.Decoder(limit: 4096)
        var writer = HPACK.Encoder(capacity: 4096, strings: .huffman)
        for block in blocks {
            #expect(try decoder.decode([Byte](hex: block.hex)) == block.fields)
            #expect(decoder.table.fields == block.table)
            #expect(decoder.table.size == block.size)
            #expect(encoder.encode(block.fields) == [Byte](hex: block.hex))
            #expect(encoder.table.fields == block.table)
            #expect(encoder.table.size == block.size)
            let octets = [Byte](hex: block.hex)
            #expect(try single.fields(of: octets) == block.fields)
            #expect(single.table == decoder.table)
            var written: [Byte] = []
            for field in block.fields {
                writer.encode(field, into: &written)
            }
            #expect(written == octets)
            #expect(writer.table == encoder.table)
        }
    }

    @Test
    func `the responses of appendix C decode and encode as printed`() throws(HPACK.Error) {
        let blocks = [
            Block(
                hex: "4803333032580770726976617465611d4d6f6e2c203231204f637420323031332032303a31333a323120474d546e1768747470733a2f2f7777772e6578616d706c652e636f6d",
                fields: [
                    HPACK.Field(text: ":status", "302"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                ],
                table: [
                    HPACK.Field(text: "location", "https://www.example.com"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: ":status", "302"),
                ],
                size: 222
            ),
            Block(
                hex: "4803333037c1c0bf",
                fields: [
                    HPACK.Field(text: ":status", "307"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                ],
                table: [
                    HPACK.Field(text: ":status", "307"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "cache-control", "private"),
                ],
                size: 222
            ),
            Block(
                hex:
                    "88c1611d4d6f6e2c203231204f637420323031332032303a31333a323220474d54c05a04677a69707738666f6f3d4153444a4b48514b425a584f5157454f50495541585157454f49553b206d61782d6167653d333630303b2076657273696f6e3d31",
                fields: [
                    HPACK.Field(text: ":status", "200"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:22 GMT"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                    HPACK.Field(text: "content-encoding", "gzip"),
                    HPACK.Field(text: "set-cookie", "foo=ASDJKHQKBZXOQWEOPIUAXQWEOIU; max-age=3600; version=1"),
                ],
                table: [
                    HPACK.Field(text: "set-cookie", "foo=ASDJKHQKBZXOQWEOPIUAXQWEOIU; max-age=3600; version=1"),
                    HPACK.Field(text: "content-encoding", "gzip"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:22 GMT"),
                ],
                size: 215
            ),
        ]
        var decoder = HPACK.Decoder(limit: 256)
        var encoder = HPACK.Encoder(capacity: 256, strings: .plain)
        var single = HPACK.Decoder(limit: 256)
        var writer = HPACK.Encoder(capacity: 256, strings: .plain)
        for block in blocks {
            #expect(try decoder.decode([Byte](hex: block.hex)) == block.fields)
            #expect(decoder.table.fields == block.table)
            #expect(decoder.table.size == block.size)
            #expect(encoder.encode(block.fields) == [Byte](hex: block.hex))
            #expect(encoder.table.fields == block.table)
            #expect(encoder.table.size == block.size)
            let octets = [Byte](hex: block.hex)
            #expect(try single.fields(of: octets) == block.fields)
            #expect(single.table == decoder.table)
            var written: [Byte] = []
            for field in block.fields {
                writer.encode(field, into: &written)
            }
            #expect(written == octets)
            #expect(writer.table == encoder.table)
        }
    }

    @Test
    func `the coded responses of appendix C decode and encode as printed`() throws(HPACK.Error) {
        let blocks = [
            Block(
                hex: "488264025885aec3771a4b6196d07abe941054d444a8200595040b8166e082a62d1bff6e919d29ad171863c78f0b97c8e9ae82ae43d3",
                fields: [
                    HPACK.Field(text: ":status", "302"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                ],
                table: [
                    HPACK.Field(text: "location", "https://www.example.com"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: ":status", "302"),
                ],
                size: 222
            ),
            Block(
                hex: "4883640effc1c0bf",
                fields: [
                    HPACK.Field(text: ":status", "307"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                ],
                table: [
                    HPACK.Field(text: ":status", "307"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:21 GMT"),
                    HPACK.Field(text: "cache-control", "private"),
                ],
                size: 222
            ),
            Block(
                hex: "88c16196d07abe941054d444a8200595040b8166e084a62d1bffc05a839bd9ab77ad94e7821dd7f2e6c7b335dfdfcd5b3960d5af27087f3672c1ab270fb5291f9587316065c003ed4ee5b1063d5007",
                fields: [
                    HPACK.Field(text: ":status", "200"),
                    HPACK.Field(text: "cache-control", "private"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:22 GMT"),
                    HPACK.Field(text: "location", "https://www.example.com"),
                    HPACK.Field(text: "content-encoding", "gzip"),
                    HPACK.Field(text: "set-cookie", "foo=ASDJKHQKBZXOQWEOPIUAXQWEOIU; max-age=3600; version=1"),
                ],
                table: [
                    HPACK.Field(text: "set-cookie", "foo=ASDJKHQKBZXOQWEOPIUAXQWEOIU; max-age=3600; version=1"),
                    HPACK.Field(text: "content-encoding", "gzip"),
                    HPACK.Field(text: "date", "Mon, 21 Oct 2013 20:13:22 GMT"),
                ],
                size: 215
            ),
        ]
        var decoder = HPACK.Decoder(limit: 256)
        var encoder = HPACK.Encoder(capacity: 256, strings: .huffman)
        var single = HPACK.Decoder(limit: 256)
        var writer = HPACK.Encoder(capacity: 256, strings: .huffman)
        for block in blocks {
            #expect(try decoder.decode([Byte](hex: block.hex)) == block.fields)
            #expect(decoder.table.fields == block.table)
            #expect(decoder.table.size == block.size)
            #expect(encoder.encode(block.fields) == [Byte](hex: block.hex))
            #expect(encoder.table.fields == block.table)
            #expect(encoder.table.size == block.size)
            let octets = [Byte](hex: block.hex)
            #expect(try single.fields(of: octets) == block.fields)
            #expect(single.table == decoder.table)
            var written: [Byte] = []
            for field in block.fields {
                writer.encode(field, into: &written)
            }
            #expect(written == octets)
            #expect(writer.table == encoder.table)
        }
    }

    @Test(arguments: [
        ("400a 6375 7374 6f6d 2d6b 6579 0d63 7573 746f 6d2d 6865 6164 6572", HPACK.Field(text: "custom-key", "custom-header"), 55),
        ("040c 2f73 616d 706c 652f 7061 7468", HPACK.Field(text: ":path", "/sample/path", .without), 0),
        ("1008 7061 7373 776f 7264 0673 6563 7265 74", HPACK.Field(text: "password", "secret", .never), 0),
        ("82", HPACK.Field(text: ":method", "GET"), 0),
    ])
    func `the representations of appendix C.2 decode and encode as printed`(
        hex: String,
        field: HPACK.Field,
        size: Int
    ) throws(HPACK.Error) {
        var decoder = HPACK.Decoder()
        var encoder = HPACK.Encoder(strings: .plain)
        #expect(try decoder.decode([Byte](hex: hex)) == [field])
        #expect(decoder.table.size == size)
        #expect(encoder.encode([field]) == [Byte](hex: hex))
        var single = HPACK.Decoder()
        var writer = HPACK.Encoder(strings: .plain)
        let octets = [Byte](hex: hex)
        #expect(try single.fields(of: octets) == [field])
        var written: [Byte] = []
        if octets[0].bitPattern & 0x80 != 0 {
            try writer.encode(index: 2, into: &written)
        } else {
            writer.encode(literal: field, into: &written)
        }
        #expect(written == octets)
    }
}
