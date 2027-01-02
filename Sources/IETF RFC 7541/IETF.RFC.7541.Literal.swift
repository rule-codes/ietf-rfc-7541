public import Byte
import Huffman
public import IETF_RFC

extension IETF.RFC.`7541` {

    @frozen public struct Literal: ~Escapable {

        public let octets: Span<Byte>

        public let isCoded: Bool

        @_lifetime(copy octets)
        public init(_ octets: Span<Byte>, isCoded: Bool) {
            self.octets = octets
            self.isCoded = isCoded
        }
    }
}

extension IETF.RFC.`7541`.Literal {

    static var coded: UInt8 { 0x80 }

    static var mask: UInt8 { 0x7F }

    @inlinable
    public var capacity: Int {
        isCoded ? octets.count * 8 / 5 : octets.count
    }

    public func write(into output: inout OutputSpan<Byte>) throws(IETF.RFC.`7541`.Error) {
        guard isCoded else {
            for index in octets.indices {
                output.append(octets[index])
            }
            return
        }
        let table = IETF.RFC.`7541`.Code.table
        var buffer: UInt64 = 0
        var held: UInt64 = 0
        var position = 0
        while true {
            while held <= 56, position != octets.count {
                buffer |= UInt64(octets[position].bitPattern) &<< (56 &- held)
                held &+= 8
                position &+= 1
            }
            guard held > 0,
                let match = table[UInt32(truncatingIfNeeded: buffer &>> 32)],
                UInt64(match.length) <= held
            else { break }
            guard match.symbol != IETF.RFC.`7541`.Code.endOfString else { throw .endOfString }
            output.append(Byte(bitPattern: UInt8(truncatingIfNeeded: match.symbol)))
            buffer &<<= UInt64(match.length)
            held &-= UInt64(match.length)
        }
        guard held < 8 else { throw .padding }
        guard buffer | (.max >> held) == .max else { throw .padding }
    }
}
