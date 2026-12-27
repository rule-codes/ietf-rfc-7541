import IETF_RFC

extension IETF.RFC.`7541` {

    enum Representation: CaseIterable {

        case indexed

        case incremental

        case sizeUpdate

        case never

        case without
    }
}

extension IETF.RFC.`7541`.Representation {

    var pattern: UInt8 {
        switch self {
        case .indexed: 0x80
        case .incremental: 0x40
        case .sizeUpdate: 0x20
        case .never: 0x10
        case .without: 0x00
        }
    }

    var mask: UInt8 {
        switch self {
        case .indexed: 0x7F
        case .incremental: 0x3F
        case .sizeUpdate: 0x1F
        case .never, .without: 0x0F
        }
    }

    init(_ octet: UInt8) {
        self = Self.allCases.first { octet & $0.pattern != 0 } ?? .without
    }
}
