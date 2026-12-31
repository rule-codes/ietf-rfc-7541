public import IETF_RFC

extension IETF.RFC.`7541`.Table {

    @frozen public struct Match: Hashable {

        public let name: Int

        public let field: Int?

        public init(name: Int, field: Int? = nil) {
            self.name = name
            self.field = field
        }
    }
}
