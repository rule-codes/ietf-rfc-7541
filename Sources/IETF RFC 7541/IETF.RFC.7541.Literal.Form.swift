public import Byte
import Huffman
import IETF_RFC

extension IETF.RFC.`7541`.Literal {

    @usableFromInline
    struct Form {

        private let isCoded: Bool

        private let length: Int

        @usableFromInline
        init(_ octets: Span<Byte>, _ strings: IETF.RFC.`7541`.Strings) {
            let coded = strings == .plain ? 0 : Self.codedLength(octets)
            self.isCoded =
                switch strings {
                case .plain: false
                case .huffman: true
                case .shortest: coded < octets.count
                }
            self.length = isCoded ? coded : octets.count
        }
    }
}

extension IETF.RFC.`7541`.Literal.Form {

    private typealias Literal = IETF.RFC.`7541`.Literal

    private var integer: IETF.RFC.`7541`.Integer {
        IETF.RFC.`7541`.Integer(length, mask: Literal.mask)
    }

    @usableFromInline
    var count: Int { integer.count + length }

    @usableFromInline
    func write(_ octets: Span<Byte>, into output: inout OutputSpan<Byte>) {
        integer.write(flags: isCoded ? Literal.coded : 0, into: &output)
        guard isCoded else {
            for index in octets.indices {
                output.append(octets[index])
            }
            return
        }
        let words = IETF.RFC.`7541`.Code.words
        var buffer: UInt64 = 0
        var held: UInt64 = 0
        for index in octets.indices {
            let word = words[Int(octets[index].bitPattern)]
            buffer = buffer << UInt64(word.length) | UInt64(word.bits)
            held &+= UInt64(word.length)
            while held >= 8 {
                held -= 8
                output.append(Byte(bitPattern: UInt8(truncatingIfNeeded: buffer >> held)))
            }
        }
        if held > 0 {
            let padding = 8 &- held
            let last = buffer << padding | ~(.max << padding)
            output.append(Byte(bitPattern: UInt8(truncatingIfNeeded: last)))
        }
    }

    private static func codedLength(_ octets: Span<Byte>) -> Int {
        let words = IETF.RFC.`7541`.Code.words
        var bits = 0
        for index in octets.indices {
            bits &+= Int(words[Int(octets[index].bitPattern)].length)
        }
        return (bits &+ 7) / 8
    }
}
