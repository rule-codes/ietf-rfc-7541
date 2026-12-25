import Byte
import IETF_RFC_7541

typealias HPACK = IETF.RFC.`7541`

extension Array where Element == Byte {
    init(hex: String) {
        let digits = hex.filter { !$0.isWhitespace }.map { $0.hexDigitValue ?? 0 }
        self = stride(from: 0, to: digits.count, by: 2).map {
            Byte(bitPattern: UInt8(digits[$0] << 4 | digits[$0 + 1]))
        }
    }
}

extension HPACK.Field {
    init(text name: String, _ value: String, _ indexing: HPACK.Field.Indexing = .incremental) {
        self.init(name: [Byte](utf8: name), value: [Byte](utf8: value), indexing: indexing)
    }
}

struct Block: Sendable {
    let hex: String
    let fields: [HPACK.Field]
    let table: [HPACK.Field]
    let size: Int
}
