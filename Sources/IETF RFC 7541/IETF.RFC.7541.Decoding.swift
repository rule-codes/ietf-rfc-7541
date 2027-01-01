public import Byte
public import Cardinal
public import IETF_RFC
public import Index

extension IETF.RFC.`7541` {

    @frozen public struct Decoding<Entry: IETF.RFC.`7541`.Entry> {

        public var table: Table.Ring<Entry>

        @usableFromInline
        var capacityLimit: Int

        @usableFromInline
        var sizeLimit: Int

        @usableFromInline
        var required: Int?

        @usableFromInline
        var listSize: Int

        @usableFromInline
        var isStarted: Bool

        @inlinable
        public init(limit: Index<Byte>.Count = 4_096, listLimit: Index<Byte>.Count = 65_536) {
            self.table = Table.Ring(capacity: limit)
            self.capacityLimit = Int(clamping: limit)
            self.sizeLimit = Int(clamping: listLimit)
            self.listSize = 0
            self.isStarted = false
        }
    }
}

extension IETF.RFC.`7541`.Decoding {

    @inlinable
    public var limit: Int { capacityLimit }

    @inlinable
    public var listLimit: Int { sizeLimit }

    @inlinable
    public mutating func resize(limit: Index<Byte>.Count) {
        self.capacityLimit = Int(clamping: limit)
        if self.limit < table.capacity {
            required = min(required ?? self.limit, self.limit)
        }
    }

    @inlinable
    public mutating func resize(listLimit: Index<Byte>.Count) {
        self.sizeLimit = Int(clamping: listLimit)
    }

    @inlinable
    public var isOverListLimit: Bool {
        listSize > listLimit
    }

    @inlinable
    public mutating func decode(
        from octets: Span<Byte>
    ) throws(IETF.RFC.`7541`.Error) -> Step? {
        var cursor = IETF.RFC.`7541`.Cursor(octets)
        guard let octet = cursor.next else { return nil }
        let representation = IETF.RFC.`7541`.Representation(octet)
        let number = try cursor.integer(mask: representation.mask)
        if representation == .sizeUpdate {
            guard !isStarted else { throw .lateSizeUpdate }
            try update(to: number)
            return .sizeUpdate(capacity: number, count: Self.count(cursor.position))
        }
        guard required == nil else { throw .missingSizeUpdate }
        let index = Index<IETF.RFC.`7541`.Field>(Ordinal(UInt(number)))
        let entry = try entry(representation, index: index, from: &cursor)
        isStarted = true
        if !isOverListLimit {
            listSize &+= entry.size
        }
        return .field(entry, count: Self.count(cursor.position))
    }

    @inlinable
    public mutating func finish() throws(IETF.RFC.`7541`.Error) {
        let isOver = isOverListLimit
        restart()
        guard !isOver else { throw .listSize }
    }

    @inlinable
    public mutating func decode(
        _ block: some Swift.Sequence<Byte>
    ) throws(IETF.RFC.`7541`.Error) -> [Entry] {
        let octets = Array(block)
        var entries: [Entry] = []
        entries.reserveCapacity(Swift.min(octets.count, 16))
        restart()
        var position = 0
        while let step = try decode(from: octets.span.extracting(droppingFirst: position)) {
            position &+= Int(clamping: step.count)
            if case .field(let entry, _) = step, !isOverListLimit {
                entries.append(entry)
            }
        }
        try finish()
        return entries
    }

    @inlinable
    public mutating func restart() {
        listSize = 0
        isStarted = false
    }

    @inlinable
    static func count(_ octets: Int) -> Index<Byte>.Count {
        Index<Byte>.Count(Cardinal(UInt(octets)))
    }

    @inlinable
    mutating func update(to capacity: Int) throws(IETF.RFC.`7541`.Error) {
        guard capacity <= limit else { throw .capacity(capacity) }
        if let required, capacity <= required {
            self.required = nil
        }
        table.resize(octets: capacity)
    }

    @inlinable
    mutating func entry(
        _ representation: IETF.RFC.`7541`.Representation,
        index: Index<IETF.RFC.`7541`.Field>,
        from cursor: inout IETF.RFC.`7541`.Cursor
    ) throws(IETF.RFC.`7541`.Error) -> Entry {
        guard representation != .indexed else {
            guard let entry = table[index] else { throw .index(index) }
            return entry
        }
        let name: Entry.Text
        if index == .zero {
            name = try Entry.Text(cursor.literal())
        } else {
            guard let entry = table[index] else { throw .index(index) }
            name = entry.name
        }
        let value = try Entry.Text(cursor.literal())
        let entry = Entry(name: name, value: value, indexing: representation.indexing)
        if representation == .incremental {
            table.insert(entry)
        }
        return entry
    }
}

extension IETF.RFC.`7541`.Decoding: Sendable where Entry: Sendable {}
extension IETF.RFC.`7541`.Decoding: Swift.Equatable where Entry: Swift.Equatable {}
extension IETF.RFC.`7541`.Decoding: Swift.Hashable where Entry: Swift.Hashable {}
