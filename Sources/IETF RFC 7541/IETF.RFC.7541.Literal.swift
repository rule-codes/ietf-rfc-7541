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

    private static var mask: UInt8 { 0x7F }

    init(_ cursor: inout IETF.RFC.`7541`.Cursor) throws(IETF.RFC.`7541`.Error) {
        let isCoded = (cursor.next ?? 0) & Self.coded != 0
        let length = try IETF.RFC.`7541`.Integer(&cursor, mask: Self.mask).value
        let data = try cursor.take(length)
        self.init(isCoded ? try Self.decoded(data) : Array(data))
    }

    private var codedLength: Int {
        (octets.reduce(0) { $0 &+ Int(Self.word($1).length) } &+ 7) / 8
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
            IETF.RFC.`7541`.Integer(octets.count, mask: Self.mask).serialize(flags: 0, into: &result)
            result += octets
            return
        }
        IETF.RFC.`7541`.Integer(length, mask: Self.mask).serialize(flags: Self.coded, into: &result)
        var buffer: UInt64 = 0
        var held: UInt64 = 0
        for octet in octets {
            let word = Self.word(octet)
            buffer = buffer << UInt64(word.length) | UInt64(word.bits)
            held &+= UInt64(word.length)
            while held >= 8 {
                held -= 8
                result.append(Byte(bitPattern: UInt8(truncatingIfNeeded: buffer >> held)))
            }
        }
        if held > 0 {
            let padding = 8 &- held
            let last = buffer << padding | ~(.max << padding)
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
        var held: UInt64 = 0
        var rest = data
        while true {
            while held <= 56, let octet = rest.popFirst() {
                buffer |= UInt64(octet.bitPattern) << (56 &- held)
                held += 8
            }
            guard held > 0,
                let match = IETF.RFC.`7541`.Code.table[UInt32(truncatingIfNeeded: buffer >> 32)],
                UInt64(match.length) <= held
            else { break }
            guard match.symbol != IETF.RFC.`7541`.Code.endOfString else { throw .endOfString }
            result.append(Byte(bitPattern: UInt8(truncatingIfNeeded: match.symbol)))
            buffer <<= UInt64(match.length)
            held -= UInt64(match.length)
        }
        guard held < 8 else { throw .padding }
        guard buffer | (.max >> held) == .max else { throw .padding }
        return result
    }
}
