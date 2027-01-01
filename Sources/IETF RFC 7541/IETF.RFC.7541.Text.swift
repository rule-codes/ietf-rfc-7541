public import Byte
public import IETF_RFC

extension IETF.RFC.`7541` {

    public protocol Text: Swift.Equatable {

        init(_ literal: borrowing IETF.RFC.`7541`.Literal) throws(IETF.RFC.`7541`.Error)

        var count: Int { get }

        func octets<Result, Failure: Swift.Error>(
            _ body: (borrowing Span<Byte>) throws(Failure) -> Result
        ) throws(Failure) -> Result
    }
}
