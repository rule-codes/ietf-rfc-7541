import Byte
import IETF_RFC

extension IETF.RFC.`7541` {

    struct Integer: Hashable {

        let value: Int

        let prefix: Int

        init(_ value: Int, prefix: Int) {
            self.value = value
            self.prefix = prefix
        }
    }
}

extension IETF.RFC.`7541`.Integer {

    static var largest: Int { Int(Int32.max) }

    private static var continuations: Int { 5 }

    private var full: Int { (1 << prefix) - 1 }

    init(_ cursor: inout IETF.RFC.`7541`.Cursor, prefix: Int) throws(IETF.RFC.`7541`.Error) {
        let full = (1 << prefix) - 1
        var value = Int(try cursor.octet()) & full
        if value == full {
            var count = 0
            var octet: UInt8
            repeat {
                guard count < Self.continuations else { throw .integer }
                octet = try cursor.octet()
                value += Int(octet & 0x7F) << (7 * count)
                count += 1
            } while octet & 0x80 != 0
            guard value <= Self.largest else { throw .integer }
        }
        self.init(value, prefix: prefix)
    }

    func serialize(flags: UInt8, into octets: inout [Byte]) {
        guard value >= full else {
            octets.append(Byte(bitPattern: flags | UInt8(value)))
            return
        }
        octets.append(Byte(bitPattern: flags | UInt8(full)))
        var rest = value - full
        while rest >= 0x80 {
            octets.append(Byte(bitPattern: UInt8(rest & 0x7F) | 0x80))
            rest >>= 7
        }
        octets.append(Byte(bitPattern: UInt8(rest)))
    }
}
