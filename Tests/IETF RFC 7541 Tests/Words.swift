import Byte
import IETF_RFC_7541

struct Words: HPACK.Text {
    let string: String

    init(_ string: String) {
        self.string = string
    }

    init(_ literal: borrowing HPACK.Literal) throws(HPACK.Error) {
        let octets = try [Byte](capacity: literal.capacity) { (span: inout OutputSpan<Byte>) throws(HPACK.Error) in
            try literal.write(into: &span)
        }
        self.string = String(decoding: octets.map(\.bitPattern), as: UTF8.self)
    }

    var count: Int { string.utf8.count }

    func octets<Result, Failure: Swift.Error>(
        _ body: (borrowing Span<Byte>) throws(Failure) -> Result
    ) throws(Failure) -> Result {
        try string.utf8.span.bytes(body)
    }
}
