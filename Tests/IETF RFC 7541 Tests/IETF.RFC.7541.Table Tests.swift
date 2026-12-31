import Byte
import IETF_RFC_7541
import Testing

@Suite
struct `IETF.RFC.7541.Table Tests` {

    @Test
    func `a table is filled, asked and resized by its holder`() {
        var table = HPACK.Table.Dynamic(capacity: 4_096)
        let first = HPACK.Field(text: "custom-key", "one")
        let second = HPACK.Field(text: "custom-key", "two")
        table.insert(first)
        table.insert(second)
        #expect(table.count == 2)
        #expect(table[62] == second)
        #expect(table[63] == first)
        #expect(table[64] == nil)
        #expect(table[0] == nil)
        #expect(table[2] == HPACK.Field(text: ":method", "GET"))
        #expect(table.match(first) == .init(name: 62, field: 63))
        #expect(table.match(HPACK.Field(text: "custom-key", "three")) == .init(name: 62))
        #expect(table.match(HPACK.Field(text: ":method", "POST")) == .init(name: 2, field: 3))
        #expect(table.match(HPACK.Field(text: "absent", "")) == nil)
        table.resize(to: 45)
        #expect(table.fields == [second])
        #expect(table.size == 45)
        table.resize(to: 0)
        #expect(table.count == 0)
        #expect(table.size == 0)
    }

    @Test
    func `the newest entry stays at 62 while older entries are evicted and the table grows`() {
        var table = HPACK.Table.Dynamic(capacity: 1_000)
        var expected: [HPACK.Field] = []
        for number in 0..<200 {
            let field = HPACK.Field(text: "n", "\(number)")
            table.insert(field)
            expected.insert(field, at: 0)
            while expected.reduce(0, { $0 + $1.size }) > 1_000 { expected.removeLast() }
            #expect(table.fields == expected)
            #expect(table[62] == field)
        }
        var fresh = HPACK.Table.Dynamic(capacity: 1_000)
        for field in expected.reversed() { fresh.insert(field) }
        #expect(fresh == table)
        #expect(fresh.hashValue == table.hashValue)
    }
}
