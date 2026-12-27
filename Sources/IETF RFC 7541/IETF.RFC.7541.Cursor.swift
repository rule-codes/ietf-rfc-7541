import Byte
import IETF_RFC

extension IETF.RFC.`7541` {

    struct Cursor {

        private var rest: ArraySlice<Byte>

        init(_ octets: [Byte]) {
            self.rest = ArraySlice(octets)
        }
    }
}

extension IETF.RFC.`7541`.Cursor {

    var next: UInt8? {
        rest.first?.bitPattern
    }

    mutating func octet() throws(IETF.RFC.`7541`.Error) -> UInt8 {
        guard let octet = rest.popFirst() else { throw .truncated }
        return octet.bitPattern
    }

    mutating func take(_ count: Int) throws(IETF.RFC.`7541`.Error) -> ArraySlice<Byte> {
        guard (0...rest.count).contains(count) else { throw .truncated }
        defer { rest = rest.dropFirst(count) }
        return rest.prefix(count)
    }
}
