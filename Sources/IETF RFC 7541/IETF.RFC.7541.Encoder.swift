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
            self.table = Table.Dynamic(capacity: capacity)
            self.strings = strings
        }
    }
}

extension IETF.RFC.`7541`.Encoder {

    public mutating func resize(to capacity: Index<Byte>.Count) {
        guard Int(clamping: capacity) != table.capacity else { return }
        table.resize(to: capacity)
        smallest = min(smallest ?? table.capacity, table.capacity)
    }

    @inlinable
    public mutating func encode(_ fields: some Swift.Sequence<IETF.RFC.`7541`.Field>) -> [Byte] {
        var result: [Byte] = []
        encode(fields, into: &result)
        return result
    }

    @inlinable
    public mutating func encode(
        _ fields: some Swift.Sequence<IETF.RFC.`7541`.Field>,
        into result: inout [Byte]
    ) {
        signal(into: &result)
        for field in fields {
            encode(field, into: &result)
        }
    }

    public mutating func encode(_ field: IETF.RFC.`7541`.Field, into result: inout [Byte]) {
        signal(into: &result)
        let match = table.match(field)
        if let index = match?.field, field.indexing != .never {
            serialize(.indexed, Int(bitPattern: index), into: &result)
            return
        }
        literal(field, name: match?.name, into: &result)
    }

    public mutating func encode(index: Index<IETF.RFC.`7541`.Field>, into result: inout [Byte]) throws(IETF.RFC.`7541`.Error) {
        guard table[index] != nil else { throw .index(index) }
        signal(into: &result)
        serialize(.indexed, Int(bitPattern: index), into: &result)
    }

    public mutating func encode(literal field: IETF.RFC.`7541`.Field, into result: inout [Byte]) {
        signal(into: &result)
        literal(field, name: table.match(field)?.name, into: &result)
    }

    @usableFromInline
    mutating func signal(into result: inout [Byte]) {
        guard let smallest else { return }
        if smallest < table.capacity {
            serialize(.sizeUpdate, smallest, into: &result)
        }
        serialize(.sizeUpdate, table.capacity, into: &result)
        self.smallest = nil
    }

    private func serialize(
        _ representation: IETF.RFC.`7541`.Representation,
        _ number: Int,
        into result: inout [Byte]
    ) {
        IETF.RFC.`7541`.Integer(number, mask: representation.mask)
            .serialize(flags: representation.pattern, into: &result)
    }

    private mutating func literal(
        _ field: IETF.RFC.`7541`.Field,
        name: Index<IETF.RFC.`7541`.Field>?,
        into result: inout [Byte]
    ) {
        let representation: IETF.RFC.`7541`.Representation =
            switch field.indexing {
            case .incremental: .incremental
            case .without: .without
            case .never: .never
            }
        serialize(representation, name.map { Int(bitPattern: $0) } ?? 0, into: &result)
        if name == nil {
            field.name.serialize(strings, into: &result)
        }
        field.value.serialize(strings, into: &result)
        if representation == .incremental {
            table.insert(field)
        }
    }
}

extension IETF.RFC.`7541`.Encoder: Swift.Equatable {}
extension IETF.RFC.`7541`.Encoder: Swift.Hashable {}
