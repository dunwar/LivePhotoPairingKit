import Foundation

/// Utilities for inspecting the pairing identifier that links the still
/// image and the movie of an Apple Live Photo.
///
/// A Live Photo is two files that only stay paired in Photos when they
/// carry the same content identifier:
///
/// - the still image (JPEG/HEIC) stores it in its XMP packet as
///   `apple-fi:ContentIdentifier`;
/// - the movie (MOV/MP4) stores it in QuickTime metadata under the key
///   `com.apple.quicktime.content.identifier`.
///
/// This library extracts both identifiers and reports whether a pair of
/// files will be recognised as one Live Photo. It only reads metadata;
/// it does not transcode or modify either file.
public enum LivePhotoPairing {

    /// Outcome of comparing a still image with a movie.
    public enum Verdict: Equatable {
        /// Both identifiers are present and equal.
        case matched(identifier: String)
        /// Both identifiers are present but differ.
        case mismatched(still: String, movie: String)
        /// The still image carries no content identifier.
        case missingStillIdentifier
        /// The movie carries no content identifier.
        case missingMovieIdentifier
        /// Neither file carries a content identifier.
        case missingBothIdentifiers
    }

    /// Normalises an identifier for comparison: trims whitespace and
    /// upper-cases it. Returns `nil` when the value is not a UUID.
    public static func normalizedIdentifier(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard UUID(uuidString: trimmed) != nil else { return nil }
        return trimmed.uppercased()
    }

    /// Generates a fresh pairing identifier.
    public static func makeIdentifier() -> String {
        UUID().uuidString.uppercased()
    }

    /// Compares the identifiers extracted from a still image and a movie.
    public static func verdict(stillIdentifier: String?, movieIdentifier: String?) -> Verdict {
        let still = stillIdentifier.flatMap(normalizedIdentifier)
        let movie = movieIdentifier.flatMap(normalizedIdentifier)
        switch (still, movie) {
        case let (.some(s), .some(m)):
            return s == m ? .matched(identifier: s) : .mismatched(still: s, movie: m)
        case (.none, .some):
            return .missingStillIdentifier
        case (.some, .none):
            return .missingMovieIdentifier
        case (.none, .none):
            return .missingBothIdentifiers
        }
    }

    /// Convenience: extracts both identifiers from file data and compares.
    public static func check(stillImageData: Data, movieData: Data) -> Verdict {
        verdict(
            stillIdentifier: StillImageMetadata.contentIdentifier(in: stillImageData),
            movieIdentifier: MovieMetadata.contentIdentifier(in: movieData)
        )
    }

    /// The XMP packet fragment that carries the identifier in a still
    /// image, in the shape Photos writes. Useful when authoring a still
    /// image that must pair with an existing movie.
    public static func xmpPacket(identifier: String) -> String? {
        guard let id = normalizedIdentifier(identifier) else { return nil }
        return """
        <x:xmpmeta xmlns:x="adobe:ns:meta/"><rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#"><rdf:Description rdf:about="" xmlns:apple-fi="http://ns.apple.com/faceinfo/1.0/"><apple-fi:ContentIdentifier>\(id)</apple-fi:ContentIdentifier></rdf:Description></rdf:RDF></x:xmpmeta>
        """
    }
}
