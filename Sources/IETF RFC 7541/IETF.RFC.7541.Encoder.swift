public import Byte
public import Cardinal
public import IETF_RFC
public import Index

extension IETF.RFC.`7541` {

    @frozen public struct Encoder {

        public private(set) var table: Table.Dynamic

        public let strings: Strings

        private var smallest: Int?

        public init(capacity: Index<Byte>.Count = 4_096, strings: Strings = .shortest) {
            self.table = Table.Dynamic(capacity: Int(clamping: capacity))
            self.strings = strings
        }
    }
}

extension IETF.RFC.`7541`.Encoder {

    public mutating func resize(to capacity: Index<Byte>.Count) {
        let capacity = Int(clamping: capacity)
        guard capacity != table.capacity else { return }
        table.resize(to: capacity)
        smallest = min(smallest ?? table.capacity, table.capacity)
    }

    public mutating func encode(_ fields: some Swift.Sequence<IETF.RFC.`7541`.Field>) -> [Byte] {
        var result: [Byte] = []
        if let smallest {
            if smallest < table.capacity {
                serialize(.sizeUpdate, smallest, into: &result)
            }
            serialize(.sizeUpdate, table.capacity, into: &result)
            self.smallest = nil
        }
        for field in fields {
            serialize(field, into: &result)
        }
        return result
    }

    private func serialize(
        _ representation: IETF.RFC.`7541`.Representation,
        _ number: Int,
        into result: inout [Byte]
    ) {
        IETF.RFC.`7541`.Integer(number, mask: representation.mask)
            .serialize(flags: representation.pattern, into: &result)
    }

    private mutating func serialize(_ field: IETF.RFC.`7541`.Field, into result: inout [Byte]) {
        let match = table.match(field)
        if let index = match.field, field.indexing != .never {
            serialize(.indexed, index, into: &result)
            return
        }
        let representation: IETF.RFC.`7541`.Representation =
            switch field.indexing {
            case .incremental: .incremental
            case .without: .without
            case .never: .never
            }
        serialize(representation, match.name ?? 0, into: &result)
        if match.name == nil {
            IETF.RFC.`7541`.Literal(field.name).serialize(strings, into: &result)
        }
        IETF.RFC.`7541`.Literal(field.value).serialize(strings, into: &result)
        if representation == .incremental {
            table.insert(field)
        }
    }
}

extension IETF.RFC.`7541`.Encoder: Swift.Equatable {}
extension IETF.RFC.`7541`.Encoder: Swift.Hashable {}
