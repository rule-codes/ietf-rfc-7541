public import IETF_RFC

extension IETF.RFC.`7541` {

    @frozen public enum Error: Swift::Error, Hashable {

        case truncated

        case integer

        case index(Int)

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
