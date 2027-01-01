public import Byte
public import IETF_RFC
public import Index

extension IETF.RFC.`7541`.Decoding {

    @frozen public enum Step {

        case field(Entry, count: Index<Byte>.Count)

        case sizeUpdate(capacity: Int, count: Index<Byte>.Count)
    }
}

extension IETF.RFC.`7541`.Decoding.Step {

    @inlinable
    public var count: Index<Byte>.Count {
        switch self {
        case .field(_, let count), .sizeUpdate(_, let count): count
        }
    }
}

extension IETF.RFC.`7541`.Decoding.Step: Sendable where Entry: Sendable {}
extension IETF.RFC.`7541`.Decoding.Step: Swift.Equatable where Entry: Swift.Equatable {}
extension IETF.RFC.`7541`.Decoding.Step: Swift.Hashable where Entry: Swift.Hashable {}
