public import IETF_RFC

extension IETF.RFC.`7541`.Table {

    @frozen public struct Dynamic: Hashable {

        public private(set) var fields: [IETF.RFC.`7541`.Field] = []

        public private(set) var size = 0

        public private(set) var capacity: Int

        init(capacity: Int) {
            self.capacity = capacity
        }
    }
}

extension IETF.RFC.`7541`.Table.Dynamic {

    subscript(index: Int) -> IETF.RFC.`7541`.Field? {
        let fixed = IETF.RFC.`7541`.Table.Static.fields
        guard index > 0 else { return nil }
        guard index > fixed.count else { return fixed[index - 1] }
        let position = index - fixed.count - 1
        return position < fields.count ? fields[position] : nil
    }

    mutating func insert(_ field: IETF.RFC.`7541`.Field) {
        guard field.size <= capacity else {
            fields.removeAll()
            size = 0
            return
        }
        evict(to: capacity - field.size)
        fields.insert(field, at: 0)
        size += field.size
    }

    mutating func resize(to capacity: Int) {
        self.capacity = capacity
        evict(to: self.capacity)
    }

    private mutating func evict(to limit: Int) {
        while size > limit, let oldest = fields.popLast() {
            size -= oldest.size
        }
    }

    func match(_ field: IETF.RFC.`7541`.Field) -> (field: Int?, name: Int?) {
        let fixed = IETF.RFC.`7541`.Table.Static.fields
        var name: Int?
        for (offset, entry) in [fixed, fields].joined().enumerated() where entry.name == field.name {
            if entry.value == field.value {
                return (offset + 1, name ?? offset + 1)
            }
            name = name ?? offset + 1
        }
        return (nil, name)
    }
}
