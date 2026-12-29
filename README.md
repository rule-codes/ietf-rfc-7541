# ietf-rfc-7541

An independent implementation of IETF RFC 7541. Not affiliated with, endorsed by or certified by the IETF.

RFC 7541: HPACK, header compression for HTTP/2.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-7541", branch: "main")`
- `.product(name: "IETF RFC 7541", package: "ietf-rfc-7541")`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `IETF RFC 7541` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_7541

- `IETF.RFC.7541` (enum)
- `IETF.RFC.7541.Decoder` (struct)
- `IETF.RFC.7541.Encoder` (struct)
- `IETF.RFC.7541.Encoder.Strings` (enum)
- `IETF.RFC.7541.Error` (enum)
- `IETF.RFC.7541.Field` (struct)
- `IETF.RFC.7541.Field.Indexing` (enum)
- `IETF.RFC.7541.Table` (enum)
- `IETF.RFC.7541.Table.Dynamic` (struct)
- `IETF.RFC.7541.Table.Static` (enum)
