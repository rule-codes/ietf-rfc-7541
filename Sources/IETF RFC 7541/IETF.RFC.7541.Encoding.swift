public import Byte
public import Cardinal
public import IETF_RFC
public import Index

extension IETF.RFC.`7541` {

    @frozen public struct Encoding<Entry: IETF.RFC.`7541`.Entry> {

        public var table: Table.Ring<Entry>

        public let strings: Strings

        @usableFromInline
        var smallest: Int?

        @inlinable
        public init(capacity: Index<Byte>.Count = 4_096, strings: Strings = .shortest) {
            self.table = Table.Ring(capacity: capacity)
            self.strings = strings
        }
    }
}

extension IETF.RFC.`7541`.Encoding {

    @inlinable
    public mutating func resize(to capacity: Index<Byte>.Count) {
        guard Int(clamping: capacity) != table.capacity else { return }
        table.resize(to: capacity)
        smallest = min(smallest ?? table.capacity, table.capacity)
    }

    @inlinable
    public mutating func encode(_ entries: some Swift.Sequence<Entry>) -> [Byte] {
        var result: [Byte] = []
        encode(entries, into: &result)
        return result
    }

    @inlinable
    public mutating func encode(
        _ entries: some Swift.Sequence<Entry>,
        into output: inout some IETF.RFC.`7541`.Output
    ) {
        signal(into: &output)
        for entry in entries {
            encode(entry, into: &output)
        }
    }

    @inlinable
    public mutating func encode(_ entry: Entry, into output: inout some IETF.RFC.`7541`.Output) {
        signal(into: &output)
        let match = table.match(entry)
        if let index = match?.field, entry.indexing != .never {
            write(.indexed, Int(bitPattern: index), into: &output)
            return
        }
        literal(entry, name: match?.name, into: &output)
    }

    @inlinable
    public mutating func encode(
        index: Index<IETF.RFC.`7541`.Field>,
        into output: inout some IETF.RFC.`7541`.Output
    ) throws(IETF.RFC.`7541`.Error) {
        guard table[index] != nil else { throw .index(index) }
        signal(into: &output)
        write(.indexed, Int(bitPattern: index), into: &output)
    }

    @inlinable
    public mutating func encode(literal entry: Entry, into output: inout some IETF.RFC.`7541`.Output) {
        signal(into: &output)
        literal(entry, name: table.match(entry)?.name, into: &output)
    }

    @inlinable
    public mutating func signal(into output: inout some IETF.RFC.`7541`.Output) {
        guard let smallest else { return }
        if smallest < table.capacity {
            write(.sizeUpdate, smallest, into: &output)
        }
        write(.sizeUpdate, table.capacity, into: &output)
        self.smallest = nil
    }

    @inlinable
    func write(
        _ representation: IETF.RFC.`7541`.Representation,
        _ number: Int,
        into output: inout some IETF.RFC.`7541`.Output
    ) {
        output.append(addingCapacity: representation.count(number)) { span in
            representation.write(number, into: &span)
        }
    }

    @inlinable
    mutating func literal(
        _ entry: Entry,
        name index: Index<IETF.RFC.`7541`.Field>?,
        into output: inout some IETF.RFC.`7541`.Output
    ) {
        let representation = IETF.RFC.`7541`.Representation(entry.indexing)
        let number = index.map { Int(bitPattern: $0) } ?? 0
        let name = index == nil ? entry.name.octets { IETF.RFC.`7541`.Literal.Form($0, strings) } : nil
        let value = entry.value.octets { IETF.RFC.`7541`.Literal.Form($0, strings) }
        let count = representation.count(number) + (name?.count ?? 0) + value.count
        output.append(addingCapacity: count) { span in
            representation.write(number, into: &span)
            if let name {
                entry.name.octets { name.write($0, into: &span) }
            }
            entry.value.octets { value.write($0, into: &span) }
        }
        if representation == .incremental {
            table.insert(entry)
        }
    }
}

extension IETF.RFC.`7541`.Encoding: Sendable where Entry: Sendable {}
extension IETF.RFC.`7541`.Encoding: Swift.Equatable where Entry: Swift.Equatable {}
extension IETF.RFC.`7541`.Encoding: Swift.Hashable where Entry: Swift.Hashable {}
