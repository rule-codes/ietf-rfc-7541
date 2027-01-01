public import Byte
import IETF_RFC

extension IETF.RFC.`7541` {

    @usableFromInline
    enum Representation: CaseIterable {

        case indexed

        case incremental

        case sizeUpdate

        case never

        case without
    }
}

extension IETF.RFC.`7541`.Representation {

    @usableFromInline
    var pattern: UInt8 {
        switch self {
        case .indexed: 0x80
        case .incremental: 0x40
        case .sizeUpdate: 0x20
        case .never: 0x10
        case .without: 0x00
        }
    }

    @usableFromInline
    var mask: UInt8 {
        switch self {
        case .indexed: 0x7F
        case .incremental: 0x3F
        case .sizeUpdate: 0x1F
        case .never, .without: 0x0F
        }
    }

    @usableFromInline
    init(_ octet: UInt8) {
        self = Self.allCases.first { octet & $0.pattern != 0 } ?? .without
    }

    @usableFromInline
    init(_ indexing: IETF.RFC.`7541`.Field.Indexing) {
        self =
            switch indexing {
            case .incremental: .incremental
            case .without: .without
            case .never: .never
            }
    }

    @usableFromInline
    var indexing: IETF.RFC.`7541`.Field.Indexing {
        switch self {
        case .never: .never
        case .without: .without
        case .indexed, .incremental, .sizeUpdate: .incremental
        }
    }

    @usableFromInline
    func count(_ number: Int) -> Int {
        IETF.RFC.`7541`.Integer(number, mask: mask).count
    }

    @usableFromInline
    func write(_ number: Int, into output: inout OutputSpan<Byte>) {
        IETF.RFC.`7541`.Integer(number, mask: mask).write(flags: pattern, into: &output)
    }
}
