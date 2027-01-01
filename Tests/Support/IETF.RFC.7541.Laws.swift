public import IETF_RFC_7541

extension IETF.RFC.`7541` {

    public enum Laws {}
}

extension IETF.RFC.`7541`.Laws {

    public static func keepsOctets<Text: IETF.RFC.`7541`.Text>(_: Text.Type, _ octets: [Byte]) -> Bool {
        do throws(IETF.RFC.`7541`.Error) {
            let text = try Text(IETF.RFC.`7541`.Literal(octets.span, isCoded: false))
            let held = text.octets { span in span.indices.map { span[$0] } }
            return held == octets && text.count == octets.count
        } catch {
            return false
        }
    }

    public static func holdsStaticTable<Entry: IETF.RFC.`7541`.Entry>(_: Entry.Type) -> Bool {
        let fields = IETF.RFC.`7541`.Table.Static.fields
        return Entry.fixed.count == fields.count
            && zip(Entry.fixed, fields).allSatisfy { entry, field in
                entry.name.octets { span in span.indices.map { span[$0] } } == Array(field.name)
                    && entry.value.octets { span in span.indices.map { span[$0] } } == Array(field.value)
                    && entry.size == field.size && entry.isNamed(as: entry)
            }
    }

    public static func namesShareLength<Entry: IETF.RFC.`7541`.Entry>(_ lhs: Entry, _ rhs: Entry) -> Bool {
        !lhs.isNamed(as: rhs) || lhs.name.count == rhs.name.count
    }

    public static func appends<Output: IETF.RFC.`7541`.Output>(
        _ octets: [Byte],
        to output: Output,
        reading: (Output) -> [Byte]
    ) -> Bool {
        var written = output
        written.append(addingCapacity: octets.count + 1) { span in
            for octet in octets {
                span.append(octet)
            }
        }
        return reading(written) == reading(output) + octets
    }
}
