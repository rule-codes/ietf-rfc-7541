public import Byte
public import Cardinal
public import IETF_RFC
public import Index

extension IETF.RFC.`7541` {

    @frozen public struct Decoder {

        public private(set) var table: Table.Dynamic

        public private(set) var limit: Int

        public let listLimit: Int

        private var required: Int?

        public init(limit: Index<Byte>.Count = 4_096, listLimit: Index<Byte>.Count = 65_536) {
            self.table = Table.Dynamic(capacity: Int(clamping: limit))
            self.limit = Int(clamping: limit)
            self.listLimit = Int(clamping: listLimit)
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

    public mutating func decode(
        _ block: some Swift.Sequence<Byte>
    ) throws(IETF.RFC.`7541`.Error) -> [IETF.RFC.`7541`.Field] {
        var cursor = IETF.RFC.`7541`.Cursor(Array(block))
        var fields: [IETF.RFC.`7541`.Field] = []
        var room: Int? = listLimit
        var isStarted = false
        while let octet = cursor.next {
            let representation = IETF.RFC.`7541`.Representation(octet)
            let number = try IETF.RFC.`7541`.Integer(&cursor, mask: representation.mask).value
            if representation == .sizeUpdate {
                guard !isStarted else { throw .lateSizeUpdate }
                try update(to: number)
                continue
            }
            guard required == nil else { throw .missingSizeUpdate }
            isStarted = true
            let field = try field(representation, index: number, from: &cursor)
            if let left = room, field.size <= left {
                room = left - field.size
                fields.append(field)
            } else {
                room = nil
            }
        }
        guard room != nil else { throw .listSize }
        return fields
    }

    private mutating func update(to capacity: Int) throws(IETF.RFC.`7541`.Error) {
        guard capacity <= limit else { throw .capacity(capacity) }
        if let required, capacity <= required {
            self.required = nil
        }
        table.resize(to: capacity)
    }

    private mutating func field(
        _ representation: IETF.RFC.`7541`.Representation,
        index: Int,
        from cursor: inout IETF.RFC.`7541`.Cursor
    ) throws(IETF.RFC.`7541`.Error) -> IETF.RFC.`7541`.Field {
        guard representation != .indexed else {
            guard let entry = table[index] else { throw .index(index) }
            return entry
        }
        let name: [Byte]
        if index == 0 {
            name = try IETF.RFC.`7541`.Literal(&cursor).octets
        } else {
            guard let entry = table[index] else { throw .index(index) }
            name = entry.name
        }
        let value = try IETF.RFC.`7541`.Literal(&cursor).octets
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
