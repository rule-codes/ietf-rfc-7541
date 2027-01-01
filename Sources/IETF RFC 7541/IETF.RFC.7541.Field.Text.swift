public import Byte
public import IETF_RFC

extension IETF.RFC.`7541`.Field {

    @frozen public struct Text {

        private var inline: InlineArray<15, Byte>

        private var held: Int

        private var spilled: [Byte]

        init() {
            self.inline = InlineArray(repeating: Byte(bitPattern: 0))
            self.held = 0
            self.spilled = []
        }
    }
}

extension IETF.RFC.`7541`.Field.Text {

    public init(_ octets: some Swift.Sequence<Byte>) {
        self.init()
        let expected = octets.underestimatedCount
        for octet in octets {
            append(octet, reserving: expected)
        }
    }

    init(copying octets: Span<Byte>) {
        self.init()
        for index in octets.indices {
            append(octets[index], reserving: octets.count)
        }
    }

    mutating func append(_ octet: Byte, reserving bound: Int) {
        guard spilled.isEmpty else {
            spilled.append(octet)
            return
        }
        guard held == inline.count else {
            inline[held] = octet
            held &+= 1
            return
        }
        spilled.reserveCapacity(Swift.max(bound, held &+ 1))
        for index in 0..<held {
            spilled.append(inline[index])
        }
        spilled.append(octet)
    }

    public var span: Span<Byte> {
        @_lifetime(borrow self)
        borrowing get {
            guard spilled.isEmpty else { return spilled.span }
            return inline.span.extracting(first: held)
        }
    }
}

extension IETF.RFC.`7541`.Field.Text: IETF.RFC.`7541`.Text {

    public init(_ literal: borrowing IETF.RFC.`7541`.Literal) throws(IETF.RFC.`7541`.Error) {
        guard literal.isCoded else {
            self.init(copying: literal.octets)
            return
        }
        self = try withTemporaryAllocation(
            of: Byte.self,
            capacity: literal.capacity
        ) { (output: inout OutputSpan<Byte>) throws(IETF.RFC.`7541`.Error) -> Self in
            try literal.write(into: &output)
            return Self(copying: output.span)
        }
    }

    public func octets<Result, Failure: Swift.Error>(
        _ body: (borrowing Span<Byte>) throws(Failure) -> Result
    ) throws(Failure) -> Result {
        try body(span)
    }
}

extension IETF.RFC.`7541`.Field.Text: Swift.RandomAccessCollection {

    public var startIndex: Int { 0 }

    public var endIndex: Int { spilled.isEmpty ? held : spilled.count }

    public subscript(position: Int) -> Byte {
        guard spilled.isEmpty else { return spilled[position] }
        precondition(position >= 0 && position < held, "the position is outside the text")
        return inline[position]
    }
}

extension IETF.RFC.`7541`.Field.Text: Swift.Hashable {

    public static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.count == rhs.count && lhs.elementsEqual(rhs)
    }

    public func hash(into hasher: inout Swift.Hasher) {
        hasher.combine(count)
        for octet in self {
            hasher.combine(octet)
        }
    }
}
