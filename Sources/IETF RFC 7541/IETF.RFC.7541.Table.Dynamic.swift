public import Byte
public import Cardinal
public import IETF_RFC
public import Index

extension IETF.RFC.`7541`.Table {

    @frozen public struct Dynamic {

        private var slots: [IETF.RFC.`7541`.Field?]

        private var newest: Int

        public private(set) var count: Int

        public private(set) var size: Int

        public private(set) var capacity: Int

        public init(capacity: Index<Byte>.Count = 4_096) {
            self.slots = []
            self.newest = 0
            self.count = 0
            self.size = 0
            self.capacity = Int(clamping: capacity)
        }
    }
}

extension IETF.RFC.`7541`.Table.Dynamic {

    public var fields: [IETF.RFC.`7541`.Field] {
        (0..<count).compactMap { slots[slot($0)] }
    }

    public subscript(index: Index<IETF.RFC.`7541`.Field>) -> IETF.RFC.`7541`.Field? {
        let index = Int(bitPattern: index)
        let fixed = IETF.RFC.`7541`.Table.Static.fields
        guard index > 0 else { return nil }
        guard index > fixed.count else { return fixed[index - 1] }
        let position = index - fixed.count - 1
        return position < count ? slots[slot(position)] : nil
    }

    public func match(_ field: IETF.RFC.`7541`.Field) -> IETF.RFC.`7541`.Table.Match? {
        var name: Index<IETF.RFC.`7541`.Field>?
        var number: UInt = 0
        for entry in IETF.RFC.`7541`.Table.Static.fields {
            number &+= 1
            let index = Index<IETF.RFC.`7541`.Field>(Ordinal(number))
            guard entry.name == field.name else { continue }
            guard entry.value != field.value else { return .init(name: name ?? index, field: index) }
            name = name ?? index
        }
        for position in 0..<count {
            number &+= 1
            let index = Index<IETF.RFC.`7541`.Field>(Ordinal(number))
            guard let entry = slots[slot(position)], entry.name == field.name else { continue }
            guard entry.value != field.value else { return .init(name: name ?? index, field: index) }
            name = name ?? index
        }
        return name.map { .init(name: $0) }
    }

    public mutating func insert(_ field: IETF.RFC.`7541`.Field) {
        guard field.size <= capacity else {
            evict(to: 0)
            return
        }
        evict(to: capacity - field.size)
        if count == slots.count {
            grow()
        }
        newest = (newest == 0 ? slots.count : newest) - 1
        slots[newest] = field
        count &+= 1
        size &+= field.size
    }

    public mutating func resize(to capacity: Index<Byte>.Count) {
        resize(octets: Int(clamping: capacity))
    }

    mutating func resize(octets: Int) {
        self.capacity = octets
        evict(to: octets)
    }

    private func slot(_ position: Int) -> Int {
        let slot = newest &+ position
        return slot < slots.count ? slot : slot &- slots.count
    }

    private mutating func grow() {
        var larger: [IETF.RFC.`7541`.Field?] = []
        let room = Swift.max(8, slots.count * 2)
        larger.reserveCapacity(room)
        for position in 0..<count {
            larger.append(slots[slot(position)])
        }
        while larger.count < room {
            larger.append(nil)
        }
        slots = larger
        newest = 0
    }

    private mutating func evict(to limit: Int) {
        while size > limit, count > 0 {
            let oldest = slot(count - 1)
            size &-= slots[oldest]?.size ?? 0
            slots[oldest] = nil
            count &-= 1
        }
    }
}

extension IETF.RFC.`7541`.Table.Dynamic: Swift.Hashable {

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.capacity == rhs.capacity && lhs.size == rhs.size && lhs.count == rhs.count
            && (0..<lhs.count).allSatisfy { lhs.slots[lhs.slot($0)] == rhs.slots[rhs.slot($0)] }
    }

    public func hash(into hasher: inout Swift.Hasher) {
        hasher.combine(capacity)
        hasher.combine(count)
        for position in 0..<count {
            hasher.combine(slots[slot(position)])
        }
    }
}
