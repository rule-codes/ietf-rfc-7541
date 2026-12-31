public import Byte
public import IETF_RFC
public import Index

extension IETF.RFC.`7541`.Decoder {

    @frozen public enum Step: Hashable {

        case field(IETF.RFC.`7541`.Field, count: Index<Byte>.Count)

        case sizeUpdate(capacity: Int, count: Index<Byte>.Count)
    }
}

extension IETF.RFC.`7541`.Decoder.Step {

    public var count: Index<Byte>.Count {
        switch self {
        case .field(_, let count), .sizeUpdate(_, let count): count
        }
    }
}
