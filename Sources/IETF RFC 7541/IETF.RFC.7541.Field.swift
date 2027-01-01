public import Byte
public import IETF_RFC

extension IETF.RFC.`7541` {

    @frozen public struct Field: Hashable {

        public let name: Text

        public let value: Text

        public let indexing: Indexing

        public init(name: Text, value: Text, indexing: Indexing = .incremental) {
            self.name = name
            self.value = value
            self.indexing = indexing
        }

        public init(name: [Byte], value: [Byte], indexing: Indexing = .incremental) {
            self.init(name: Text(name), value: Text(value), indexing: indexing)
        }
    }
}

extension IETF.RFC.`7541`.Field: IETF.RFC.`7541`.Entry {

    public static var fixed: [Self] { IETF.RFC.`7541`.Table.Static.fields }
}

extension IETF.RFC.`7541`.Field {

    public static var overhead: Int { 32 }

    init(_ name: String, _ value: String = "") {
        self.init(name: [Byte](utf8: name), value: [Byte](utf8: value))
    }
}
