import Byte
import IETF_RFC

extension IETF.RFC.`7541` {

    @usableFromInline
    struct Cursor: ~Escapable {

        private let octets: Span<Byte>

        @usableFromInline
        private(set) var position: Int

        @usableFromInline
        @_lifetime(copy octets)
        init(_ octets: Span<Byte>) {
            self.octets = octets
            self.position = 0
        }
    }
}

extension IETF.RFC.`7541`.Cursor {

    @usableFromInline
    var next: UInt8? {
        position < octets.count ? octets[position].bitPattern : nil
    }

    mutating func octet() throws(IETF.RFC.`7541`.Error) -> UInt8 {
        guard let octet = next else { throw .truncated }
        position &+= 1
        return octet
    }

    @usableFromInline
    mutating func integer(mask: UInt8) throws(IETF.RFC.`7541`.Error) -> Int {
        try IETF.RFC.`7541`.Integer(&self, mask: mask).value
    }

    @usableFromInline
    @_lifetime(copy self)
    mutating func literal() throws(IETF.RFC.`7541`.Error) -> IETF.RFC.`7541`.Literal {
        let isCoded = (next ?? 0) & IETF.RFC.`7541`.Literal.coded != 0
        let length = try integer(mask: IETF.RFC.`7541`.Literal.mask)
        return try IETF.RFC.`7541`.Literal(take(length), isCoded: isCoded)
    }

    @_lifetime(copy self)
    private mutating func take(_ length: Int) throws(IETF.RFC.`7541`.Error) -> Span<Byte> {
        let left = octets.count - position
        guard length <= left else { throw .string(length: length, left: left) }
        let start = position
        position &+= length
        return octets.extracting(start..<position)
    }
}
