import Byte
import Huffman
import IETF_RFC

extension IETF.RFC.`7541` {

    struct Literal: Hashable {

        let octets: [Byte]

        init(_ octets: [Byte]) {
            self.octets = octets
        }
    }
}

extension IETF.RFC.`7541`.Literal {

    private static var coded: UInt8 { 0x80 }

    init(_ cursor: inout IETF.RFC.`7541`.Cursor) throws(IETF.RFC.`7541`.Error) {
        let isCoded = (cursor.next ?? 0) & Self.coded != 0
        let length = try IETF.RFC.`7541`.Integer(&cursor, prefix: 7).value
        let data = try cursor.take(length)
        self.init(isCoded ? try Self.decoded(data) : Array(data))
    }

    private var codedLength: Int {
        (octets.reduce(0) { $0 + Int(Self.word($1).length) } + 7) / 8
    }

    func serialize(_ strings: IETF.RFC.`7541`.Encoder.Strings, into result: inout [Byte]) {
        let length = codedLength
        let isCoded =
            switch strings {
            case .plain: false
            case .huffman: true
            case .shortest: length < octets.count
            }
        guard isCoded else {
            IETF.RFC.`7541`.Integer(octets.count, prefix: 7).serialize(flags: 0, into: &result)
            result += octets
            return
        }
        IETF.RFC.`7541`.Integer(length, prefix: 7).serialize(flags: Self.coded, into: &result)
        var buffer: UInt64 = 0
        var held = 0
        for octet in octets {
            let word = Self.word(octet)
            buffer = buffer << UInt64(word.length) | UInt64(word.bits)
            held += Int(word.length)
            while held >= 8 {
                held -= 8
                result.append(Byte(bitPattern: UInt8(truncatingIfNeeded: buffer >> UInt64(held))))
            }
        }
        if held > 0 {
            let padding = UInt64(8 - held)
            let last = buffer << padding | ((1 << padding) - 1)
            result.append(Byte(bitPattern: UInt8(truncatingIfNeeded: last)))
        }
    }

    private static func word(_ octet: Byte) -> Huffman.Word {
        guard let word = IETF.RFC.`7541`.Code.huffman[UInt16(octet.bitPattern)] else {
            preconditionFailure("the code of RFC 7541 Appendix B holds every octet")
        }
        return word
    }

    private static func decoded(_ data: ArraySlice<Byte>) throws(IETF.RFC.`7541`.Error) -> [Byte] {
        var result: [Byte] = []
        result.reserveCapacity(data.count * 8 / 5)
        var buffer: UInt64 = 0
        var held = 0
        var rest = data[...]
        while true {
            while held <= 56, let octet = rest.popFirst() {
                buffer |= UInt64(octet.bitPattern) << UInt64(56 - held)
                held += 8
            }
            guard held > 0,
                let match = IETF.RFC.`7541`.Code.table[UInt32(truncatingIfNeeded: buffer >> 32)],
                Int(match.length) <= held
            else { break }
            guard match.symbol != IETF.RFC.`7541`.Code.endOfString else { throw .endOfString }
            result.append(Byte(bitPattern: UInt8(truncatingIfNeeded: match.symbol)))
            buffer <<= UInt64(match.length)
            held -= Int(match.length)
        }
        guard held < 8 else { throw .padding }
        guard held == 0 || buffer >> UInt64(64 - held) == (1 << UInt64(held)) - 1 else { throw .padding }
        return result
    }
}
