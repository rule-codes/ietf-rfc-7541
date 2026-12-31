public import IETF_RFC
public import Index

extension IETF.RFC.`7541`.Table {

    @frozen public struct Match: Hashable {

        public let name: Index<IETF.RFC.`7541`.Field>

        public let field: Index<IETF.RFC.`7541`.Field>?

        public init(name: Index<IETF.RFC.`7541`.Field>, field: Index<IETF.RFC.`7541`.Field>? = nil) {
            self.name = name
            self.field = field
        }
    }
}
