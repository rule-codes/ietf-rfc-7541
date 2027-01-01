import Byte
import IETF_RFC

extension IETF.RFC.`7541` {

    struct Integer: Hashable {

        let value: Int

        let mask: UInt8

        init(_ value: Int, mask: UInt8) {
            self.value = value
            self.mask = mask
        }
    }
}

extension IETF.RFC.`7541`.Integer {

    private static var largest: UInt64 { UInt64(Int32.max) }

    init(_ cursor: inout IETF.RFC.`7541`.Cursor, mask: UInt8) throws(IETF.RFC.`7541`.Error) {
        let first = try cursor.octet() & mask
        guard first == mask else {
            self.init(Int(first), mask: mask)
            return
        }
        var rest: UInt64 = 0
        var shift: UInt64 = 0
        var octet: UInt8
        repeat {
            guard shift < 35 else { throw .integer }
            octet = try cursor.octet()
            rest |= UInt64(octet & 0x7F) << shift
            shift += 7
        } while octet & 0x80 != 0
        guard rest <= Self.largest - UInt64(mask) else { throw .integer }
        self.init(Int(rest) + Int(mask), mask: mask)
    }

    var count: Int {
        let full = Int(mask)
        guard value >= full else { return 1 }
        return 2 + (Int.bitWidth - 1 - (value - full | 1).leadingZeroBitCount) / 7
    }

    func write(flags: UInt8, into octets: inout OutputSpan<Byte>) {
        let full = Int(mask)
        guard value >= full else {
            octets.append(Byte(bitPattern: flags | UInt8(truncatingIfNeeded: value)))
            return
        }
        octets.append(Byte(bitPattern: flags | mask))
        var rest = value - full
        while rest >= 0x80 {
            octets.append(Byte(bitPattern: UInt8(truncatingIfNeeded: rest) | 0x80))
            rest >>= 7
        }
        octets.append(Byte(bitPattern: UInt8(truncatingIfNeeded: rest)))
    }
}
