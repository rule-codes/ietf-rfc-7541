import Byte
import Cardinal
import File_System
import IETF_RFC_7541
import IETF_RFC_8259
import Index
import Standard_Library_Extensions_Test_Support
import Testing

@Suite(.hang)
struct `IETF.RFC.7541 Stories Tests` {

    static let repository = "https://github.com/http2jp/hpack-test-case"
    static let commit = "8a1406e7d14bfcb6c046021f13cc15cfb162726d"
    static let licence = "MIT, a copy in Fixtures/hpack-test-case/LICENSE"

    static let collections: [(String, Int, Int)] = [
        ("go-hpack", 32, 3384),
        ("haskell-http2-linear", 32, 3384),
        ("haskell-http2-linear-huffman", 32, 3384),
        ("haskell-http2-naive", 32, 3384),
        ("haskell-http2-naive-huffman", 32, 3384),
        ("haskell-http2-static", 32, 3384),
        ("haskell-http2-static-huffman", 32, 3384),
        ("nghttp2", 32, 3384),
        ("nghttp2-16384-4096", 31, 3267),
        ("nghttp2-change-table-size", 31, 3267),
        ("node-http2-hpack", 32, 3384),
        ("python-hpack", 32, 3384),
        ("swift-nio-hpack-huffman", 32, 3384),
        ("swift-nio-hpack-plain-text", 32, 3384),
    ]

    static func story(_ collection: String, _ number: Int) throws -> IETF.RFC.`8259`.Value {
        let source = #filePath
        let folder = source.split(separator: "/", omittingEmptySubsequences: false).dropLast().joined(separator: "/")
        let name = number < 10 ? "story_0\(number).json" : "story_\(number).json"
        let path = File.Path("\(folder)/Fixtures/hpack-test-case/\(collection)/\(name)")
        return try IETF.RFC.`8259`.Decode.parse(try File.System.Read.Full.bytes(at: path))
    }

    static func fields(_ headers: IETF.RFC.`8259`.Value) throws -> [[[Byte]]] {
        var fields: [[[Byte]]] = []
        for header in try Array(#require(headers.array)) {
            for (name, value) in try #require(header.object) {
                let text = try #require(value.string)
                fields.append([[Byte](utf8: name), [Byte](utf8: text)])
            }
        }
        return fields
    }

    @Test(arguments: collections)
    func `decodes every story as the shared collection says`(collection: String, stories: Int, cases: Int) throws {
        var decoded = 0
        var differing: [String] = []
        for number in 0..<stories {
            let story = try Self.story(collection, number)
            var decoder = HPACK.Decoder()
            for test in try Array(#require(story["cases"]?.array)) {
                if let size = test["header_table_size"]?.number?.int {
                    decoder.resize(limit: Index<Byte>.Count(Cardinal(UInt(size))))
                }
                let wire = [Byte](hex: try #require(test["wire"]?.string))
                let expected = try Self.fields(#require(test["headers"]))
                do throws(IETF.RFC.`7541`.Error) {
                    let fields = try decoder.decode(wire).map { [[Byte]($0.name), [Byte]($0.value)] }
                    if fields != expected {
                        differing.append("story \(number) case \(decoded): other fields")
                    }
                } catch {
                    differing.append("story \(number) case \(decoded): \(error)")
                }
                decoded += 1
            }
        }
        #expect(decoded == cases)
        #expect(differing == [])
    }
}
