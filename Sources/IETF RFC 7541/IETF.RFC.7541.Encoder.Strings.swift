public import IETF_RFC

extension IETF.RFC.`7541`.Encoder {

    @frozen public enum Strings: Hashable {

        case shortest

        case huffman

        case plain
    }
}
