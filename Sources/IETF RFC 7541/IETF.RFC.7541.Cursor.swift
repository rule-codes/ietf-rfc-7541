import Byte
import IETF_RFC

extension IETF.RFC.`7541` {

    struct Cursor: ~Escapable {

        private let octets: Span<Byte>

        private(set) var position: Int

        @_lifetime(copy octets)
        init(_ octets: Span<Byte>) {
            self.octets = octets
            self.position = 0
        }
    }
}

extension IETF.RFC.`7541`.Cursor {

    var next: UInt8? {
        position < octets.count ? octets[position].bitPattern : nil
    }

    mutating func octet() throws(IETF.RFC.`7541`.Error) -> UInt8 {
        guard let octet = next else { throw .truncated }
        position &+= 1
        return octet
    }

    @_lifetime(copy self)
    mutating func take(_ length: Int) throws(IETF.RFC.`7541`.Error) -> Span<Byte> {
        let left = octets.count - position
        guard length <= left else { throw .string(length: length, left: left) }
        let start = position
        position &+= length
        return octets.extracting(start..<position)
    }
}
