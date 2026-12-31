import Byte
import IETF_RFC_7541
import Index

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

extension HPACK.Decoder {
    mutating func fields(of octets: [Byte]) throws(HPACK.Error) -> [HPACK.Field] {
        var fields: [HPACK.Field] = []
        var position = 0
        while let step = try decode(from: octets.span.extracting(droppingFirst: position)) {
            position += Int(clamping: step.count)
            if case .field(let field, _) = step { fields.append(field) }
        }
        try finish()
        return fields
    }
}

struct Block: Sendable {
    let hex: String
    let fields: [HPACK.Field]
    let table: [HPACK.Field]
    let size: Int
}
