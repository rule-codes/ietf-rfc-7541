import Byte
import IETF_RFC

extension IETF.RFC.`7541` {

    struct Cursor {

        private let octets: [Byte]

        private var position = 0

        init(_ octets: [Byte]) {
            self.octets = octets
        }
    }
}

extension IETF.RFC.`7541`.Cursor {

    var next: UInt8? {
        position < octets.count ? octets[position].bitPattern : nil
    }

    mutating func octet() throws(IETF.RFC.`7541`.Error) -> UInt8 {
        guard let octet = next else { throw .truncated }
        position += 1
        return octet
    }

    mutating func take(_ count: Int) throws(IETF.RFC.`7541`.Error) -> ArraySlice<Byte> {
        guard count <= octets.count - position else { throw .truncated }
        defer { position += count }
        return octets[position..<position + count]
    }
}
