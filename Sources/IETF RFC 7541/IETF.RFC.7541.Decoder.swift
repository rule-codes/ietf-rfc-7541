public import Byte
public import Cardinal
public import IETF_RFC
public import Index

extension IETF.RFC.`7541` {

    @frozen public struct Decoder {

        public private(set) var table: Table.Dynamic

        public private(set) var limit: Int

        public private(set) var listLimit: Int

        private var required: Int?

        private var listSize: Int

        private var isStarted: Bool

        public init(limit: Index<Byte>.Count = 4_096, listLimit: Index<Byte>.Count = 65_536) {
            self.table = Table.Dynamic(capacity: limit)
            self.limit = Int(clamping: limit)
            self.listLimit = Int(clamping: listLimit)
            self.listSize = 0
            self.isStarted = false
        }
    }
}

extension IETF.RFC.`7541`.Decoder {

    public mutating func resize(limit: Index<Byte>.Count) {
        self.limit = Int(clamping: limit)
        if self.limit < table.capacity {
            required = min(required ?? self.limit, self.limit)
        }
    }

    public mutating func resize(listLimit: Index<Byte>.Count) {
        self.listLimit = Int(clamping: listLimit)
    }

    public var isOverListLimit: Bool {
        listSize > listLimit
    }

    public mutating func decode(
        from octets: Span<Byte>
    ) throws(IETF.RFC.`7541`.Error) -> Step? {
        var cursor = IETF.RFC.`7541`.Cursor(octets)
        guard let octet = cursor.next else { return nil }
        let representation = IETF.RFC.`7541`.Representation(octet)
        let number = try IETF.RFC.`7541`.Integer(&cursor, mask: representation.mask).value
        if representation == .sizeUpdate {
            guard !isStarted else { throw .lateSizeUpdate }
            try update(to: number)
            return .sizeUpdate(capacity: number, count: Self.count(cursor.position))
        }
        guard required == nil else { throw .missingSizeUpdate }
        let index = Index<IETF.RFC.`7541`.Field>(Ordinal(UInt(number)))
        let field = try field(representation, index: index, from: &cursor)
        isStarted = true
        if !isOverListLimit {
            listSize &+= field.size
        }
        return .field(field, count: Self.count(cursor.position))
    }

    public mutating func finish() throws(IETF.RFC.`7541`.Error) {
        let isOver = isOverListLimit
        listSize = 0
        isStarted = false
        guard !isOver else { throw .listSize }
    }

    public mutating func decode(
        _ block: some Swift.Sequence<Byte>
    ) throws(IETF.RFC.`7541`.Error) -> [IETF.RFC.`7541`.Field] {
        let octets = Array(block)
        var fields: [IETF.RFC.`7541`.Field] = []
        fields.reserveCapacity(Swift.min(octets.count, 16))
        listSize = 0
        isStarted = false
        var position = 0
        while let step = try decode(from: octets.span.extracting(droppingFirst: position)) {
            position &+= Int(clamping: step.count)
            if case .field(let field, _) = step, !isOverListLimit {
                fields.append(field)
            }
        }
        try finish()
        return fields
    }

    private static func count(_ octets: Int) -> Index<Byte>.Count {
        Index<Byte>.Count(Cardinal(UInt(octets)))
    }

    private mutating func update(to capacity: Int) throws(IETF.RFC.`7541`.Error) {
        guard capacity <= limit else { throw .capacity(capacity) }
        if let required, capacity <= required {
            self.required = nil
        }
        table.resize(octets: capacity)
    }

    private mutating func field(
        _ representation: IETF.RFC.`7541`.Representation,
        index: Index<IETF.RFC.`7541`.Field>,
        from cursor: inout IETF.RFC.`7541`.Cursor
    ) throws(IETF.RFC.`7541`.Error) -> IETF.RFC.`7541`.Field {
        guard representation != .indexed else {
            guard let entry = table[index] else { throw .index(index) }
            return entry
        }
        let name: IETF.RFC.`7541`.Field.Text
        if index == .zero {
            name = try IETF.RFC.`7541`.Field.Text(literal: &cursor)
        } else {
            guard let entry = table[index] else { throw .index(index) }
            name = entry.name
        }
        let value = try IETF.RFC.`7541`.Field.Text(literal: &cursor)
        let indexing: IETF.RFC.`7541`.Field.Indexing =
            switch representation {
            case .never: .never
            case .without: .without
            case .indexed, .incremental, .sizeUpdate: .incremental
            }
        let field = IETF.RFC.`7541`.Field(name: name, value: value, indexing: indexing)
        if representation == .incremental {
            table.insert(field)
        }
        return field
    }
}

extension IETF.RFC.`7541`.Decoder: Swift.Equatable {}
extension IETF.RFC.`7541`.Decoder: Swift.Hashable {}
