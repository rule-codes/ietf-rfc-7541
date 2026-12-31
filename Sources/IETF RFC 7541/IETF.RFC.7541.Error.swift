public import IETF_RFC
public import Index

extension IETF.RFC.`7541` {

    @frozen public enum Error: Swift::Error, Hashable {

        case truncated

        case string(length: Int, left: Int)

        case integer

        case index(Index<IETF.RFC.`7541`.Field>)

        case padding

        case endOfString

        case capacity(Int)

        case lateSizeUpdate

        case missingSizeUpdate

        case listSize
    }
}

extension IETF.RFC.`7541`.Error {

    public var keepsTable: Bool {
        self == .listSize
    }
}
