public import IETF_RFC

extension IETF.RFC.`7541` {

    public protocol Entry {

        associatedtype Text: IETF.RFC.`7541`.Text

        static var fixed: [Self] { get }

        var name: Text { get }

        var value: Text { get }

        var indexing: IETF.RFC.`7541`.Field.Indexing { get }

        init(name: Text, value: Text, indexing: IETF.RFC.`7541`.Field.Indexing)

        func isNamed(as other: Self) -> Bool
    }
}

extension IETF.RFC.`7541`.Entry {

    @inlinable
    public var size: Int {
        name.count + value.count + IETF.RFC.`7541`.Field.overhead
    }

    @inlinable
    public func isNamed(as other: Self) -> Bool {
        name == other.name
    }
}
