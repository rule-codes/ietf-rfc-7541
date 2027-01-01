import Byte
import IETF_RFC_7541

struct Header: HPACK.Entry, Equatable {
    static let fixed = HPACK.Table.Static.fields.map {
        Header(
            name: Words(String(decoding: $0.name.map(\.bitPattern), as: UTF8.self)),
            value: Words(String(decoding: $0.value.map(\.bitPattern), as: UTF8.self)),
            indexing: .incremental
        )
    }

    let name: Words
    let value: Words
    let indexing: HPACK.Field.Indexing

    func isNamed(as other: Header) -> Bool {
        name.string.lowercased() == other.name.string.lowercased()
    }
}
