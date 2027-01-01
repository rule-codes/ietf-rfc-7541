public import Byte
public import IETF_RFC

extension IETF.RFC.`7541` {

    public protocol Output {

        mutating func append<Failure: Swift.Error>(
            addingCapacity capacity: Int,
            initializingWith initializer: (inout OutputSpan<Byte>) throws(Failure) -> Void
        ) throws(Failure)
    }
}

extension Array: IETF.RFC.`7541`.Output where Element == Byte {}
