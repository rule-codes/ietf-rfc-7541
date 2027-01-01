public import Byte
public import Cardinal
public import IETF_RFC
public import Index

extension IETF.RFC.`7541`.Table {

    @frozen public struct Ring<Entry: IETF.RFC.`7541`.Entry> {

        @usableFromInline
        var slots: [Entry?]

        @usableFromInline
        var newest: Int

        @usableFromInline
        var filled: Int

        @usableFromInline
        var used: Int

        @usableFromInline
        var allowed: Int

        @inlinable
        public init(capacity: Index<Byte>.Count = 4_096) {
            self.slots = []
            self.newest = 0
            self.filled = 0
            self.used = 0
            self.allowed = Int(clamping: capacity)
        }
    }
}

extension IETF.RFC.`7541`.Table.Ring {

    @inlinable
    public var count: Int { filled }

    @inlinable
    public var size: Int { used }

    @inlinable
    public var capacity: Int { allowed }

    @inlinable
    public var fields: [Entry] {
        (0..<count).compactMap { slots[slot($0)] }
    }

    @inlinable
    public subscript(index: Index<IETF.RFC.`7541`.Field>) -> Entry? {
        let index = Int(bitPattern: index)
        let fixed = Entry.fixed
        guard index > 0 else { return nil }
        guard index > fixed.count else { return fixed[index - 1] }
        let position = index - fixed.count - 1
        return position < count ? slots[slot(position)] : nil
    }

    @inlinable
    public func match(_ field: Entry) -> IETF.RFC.`7541`.Table.Match? {
        var name: Index<IETF.RFC.`7541`.Field>?
        let length = field.name.count
        let fixed = Entry.fixed
        let positions = IETF.RFC.`7541`.Table.Static.positions
        if length < positions.count {
            for position in positions[length] where fixed[position].isNamed(as: field) {
                let index = Index<IETF.RFC.`7541`.Field>(Ordinal(UInt(position + 1)))
                guard fixed[position].value != field.value else { return .init(name: name ?? index, field: index) }
                name = name ?? index
            }
        }
        for position in 0..<count {
            guard let entry = slots[slot(position)], entry.name.count == length, entry.isNamed(as: field) else { continue }
            let index = Index<IETF.RFC.`7541`.Field>(Ordinal(UInt(fixed.count + position + 1)))
            guard entry.value != field.value else { return .init(name: name ?? index, field: index) }
            name = name ?? index
        }
        return name.map { .init(name: $0) }
    }

    @inlinable
    public mutating func insert(_ field: Entry) {
        guard field.size <= capacity else {
            evict(to: 0)
            return
        }
        evict(to: capacity - field.size)
        if count == slots.count {
            reserve(slots: Swift.max(8, slots.count * 2))
        }
        newest = (newest == 0 ? slots.count : newest) - 1
        slots[newest] = field
        filled &+= 1
        used &+= field.size
    }

    @inlinable
    public mutating func resize(to capacity: Index<Byte>.Count) {
        resize(octets: Int(clamping: capacity))
    }

    @inlinable
    mutating func resize(octets: Int) {
        self.allowed = octets
        evict(to: octets)
    }

    @inlinable
    func slot(_ position: Int) -> Int {
        let slot = newest &+ position
        return slot < slots.count ? slot : slot &- slots.count
    }

    @inlinable
    public mutating func reserve(_ entries: Index<IETF.RFC.`7541`.Field>.Count) {
        reserve(slots: Int(clamping: entries))
    }

    @inlinable
    mutating func reserve(slots entries: Int) {
        guard entries > slots.count else { return }
        var larger: [Entry?] = []
        larger.reserveCapacity(entries)
        for position in 0..<count {
            larger.append(slots[slot(position)])
        }
        while larger.count < entries {
            larger.append(nil)
        }
        slots = larger
        newest = 0
    }

    @inlinable
    mutating func evict(to limit: Int) {
        while size > limit, count > 0 {
            let oldest = slot(count - 1)
            used &-= slots[oldest]?.size ?? 0
            slots[oldest] = nil
            filled &-= 1
        }
    }
}

extension IETF.RFC.`7541`.Table.Ring: Sendable where Entry: Sendable {}

extension IETF.RFC.`7541`.Table.Ring: Swift.Equatable where Entry: Swift.Equatable {

    @inlinable
    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.capacity == rhs.capacity && lhs.size == rhs.size && lhs.count == rhs.count
            && (0..<lhs.count).allSatisfy { lhs.slots[lhs.slot($0)] == rhs.slots[rhs.slot($0)] }
    }
}

extension IETF.RFC.`7541`.Table.Ring: Swift.Hashable where Entry: Swift.Hashable {

    @inlinable
    public func hash(into hasher: inout Swift.Hasher) {
        hasher.combine(capacity)
        hasher.combine(count)
        for position in 0..<count {
            hasher.combine(slots[slot(position)])
        }
    }
}
