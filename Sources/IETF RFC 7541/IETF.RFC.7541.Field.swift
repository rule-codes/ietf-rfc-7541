public import Byte
public import IETF_RFC

extension IETF.RFC.`7541` {

    @frozen public struct Field: Hashable, Sendable {

        public let name: [Byte]

        public let value: [Byte]

        public let indexing: Indexing

        public init(name: [Byte], value: [Byte], indexing: Indexing = .incremental) {
            self.name = name
            self.value = value
            self.indexing = indexing
        }
    }
}

extension IETF.RFC.`7541`.Field {

    public static var overhead: Int { 32 }

    public var size: Int {
        name.count + value.count + Self.overhead
    }

    init(_ name: String, _ value: String = "") {
        self.init(name: [Byte](utf8: name), value: [Byte](utf8: value))
    }
}
