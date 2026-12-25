public import IETF_RFC

extension IETF.RFC.`7541`.Field {

    @frozen public enum Indexing: Hashable, Sendable {

        case incremental

        case without

        case never
    }
}
