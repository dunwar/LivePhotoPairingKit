import XCTest
@testable import LivePhotoPairingKit

final class LivePhotoPairingKitTests: XCTestCase {

    private let identifier = "3F2504E0-4F89-41D3-9A0C-0305E82C3301"
    private let otherIdentifier = "9B1DEB4D-3B7D-4BAD-9BDD-2B0D7B3DCB6D"

    // MARK: - Fixtures

    /// Minimal JPEG: SOI, one APP1 XMP segment, SOS marker.
    private func jpeg(xmp: String) -> Data {
        var data = Data([0xFF, 0xD8])
        let payload = Data("http://ns.adobe.com/xap/1.0/\u{0}".utf8) + Data(xmp.utf8)
        let length = payload.count + 2
        data.append(contentsOf: [0xFF, 0xE1, UInt8(length >> 8), UInt8(length & 0xFF)])
        data.append(payload)
        data.append(contentsOf: [0xFF, 0xDA])
        return data
    }

    private func stillImage(identifier: String) -> Data {
        jpeg(xmp: LivePhotoPairing.xmpPacket(identifier: identifier)!)
    }

    /// Minimal MOV: ftyp box, then a meta region holding the
    /// QuickTime metadata key followed by its UUID value.
    private func movie(identifier: String?) -> Data {
        var data = Data()
        func box(_ type: String, _ payload: Data) -> Data {
            var out = Data()
            let size = payload.count + 8
            out.append(contentsOf: [
                UInt8((size >> 24) & 0xFF), UInt8((size >> 16) & 0xFF),
                UInt8((size >> 8) & 0xFF), UInt8(size & 0xFF)
            ])
            out.append(Data(type.utf8))
            out.append(payload)
            return out
        }
        data.append(box("ftyp", Data("qt  ".utf8)))
        if let identifier {
            var meta = Data([0, 0, 0, 0]) // version/flags
            meta.append(box("keys", Data(MovieMetadata.contentIdentifierKey.utf8)))
            meta.append(box("ilst", Data(identifier.utf8)))
            data.append(box("moov", box("meta", meta)))
        }
        return data
    }

    // MARK: - Still image

    func testExtractsIdentifierFromJPEGXMP() {
        XCTAssertEqual(
            StillImageMetadata.contentIdentifier(in: stillImage(identifier: identifier)),
            identifier
        )
    }

    func testExtractsAttributeFormIdentifier() {
        let xmp = "<rdf:Description apple-fi:ContentIdentifier=\"\(identifier.lowercased())\"/>"
        XCTAssertEqual(StillImageMetadata.contentIdentifier(in: jpeg(xmp: xmp)), identifier)
    }

    func testStillImageWithoutXMPHasNoIdentifier() {
        XCTAssertNil(StillImageMetadata.contentIdentifier(in: Data([0xFF, 0xD8, 0xFF, 0xDA])))
    }

    // MARK: - Movie

    func testExtractsIdentifierFromMovieMetadata() {
        XCTAssertEqual(
            MovieMetadata.contentIdentifier(in: movie(identifier: identifier)),
            identifier
        )
    }

    func testMovieWithoutMetadataHasNoIdentifier() {
        XCTAssertNil(MovieMetadata.contentIdentifier(in: movie(identifier: nil)))
    }

    func testNonMovieDataIsRejected() {
        let data = Data("\(MovieMetadata.contentIdentifierKey) \(identifier)".utf8)
        XCTAssertNil(MovieMetadata.contentIdentifier(in: data))
    }

    // MARK: - Pairing verdicts

    func testMatchedPair() {
        let verdict = LivePhotoPairing.check(
            stillImageData: stillImage(identifier: identifier),
            movieData: movie(identifier: identifier.lowercased())
        )
        XCTAssertEqual(verdict, .matched(identifier: identifier))
    }

    func testMismatchedPair() {
        let verdict = LivePhotoPairing.check(
            stillImageData: stillImage(identifier: identifier),
            movieData: movie(identifier: otherIdentifier)
        )
        XCTAssertEqual(verdict, .mismatched(still: identifier, movie: otherIdentifier))
    }

    func testMissingIdentifiers() {
        XCTAssertEqual(
            LivePhotoPairing.verdict(stillIdentifier: nil, movieIdentifier: identifier),
            .missingStillIdentifier
        )
        XCTAssertEqual(
            LivePhotoPairing.verdict(stillIdentifier: identifier, movieIdentifier: nil),
            .missingMovieIdentifier
        )
        XCTAssertEqual(
            LivePhotoPairing.verdict(stillIdentifier: nil, movieIdentifier: nil),
            .missingBothIdentifiers
        )
    }

    func testInvalidIdentifierIsRejected() {
        XCTAssertNil(LivePhotoPairing.normalizedIdentifier("not-a-uuid"))
        XCTAssertNil(LivePhotoPairing.xmpPacket(identifier: "nope"))
    }

    func testGeneratedIdentifierIsValid() {
        let generated = LivePhotoPairing.makeIdentifier()
        XCTAssertEqual(LivePhotoPairing.normalizedIdentifier(generated), generated)
    }
}
