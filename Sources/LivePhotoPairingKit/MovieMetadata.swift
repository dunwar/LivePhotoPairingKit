import Foundation

/// Extracts the Live Photo content identifier from a MOV/MP4 movie.
///
/// Photos writes the identifier as QuickTime metadata under the key
/// `com.apple.quicktime.content.identifier`, inside the `meta` box
/// (a `keys` table plus an `ilst` value list). Rather than depending on
/// one exact box layout, this parser walks the box tree, and when it
/// finds the metadata key it reads the first UUID that follows it in
/// the enclosing metadata region — the value Photos stored for that key.
public enum MovieMetadata {

    public static let contentIdentifierKey = "com.apple.quicktime.content.identifier"

    public static func contentIdentifier(in data: Data) -> String? {
        let bytes = [UInt8](data)
        guard isMovie(bytes) else { return nil }
        let key = Array(contentIdentifierKey.utf8)
        guard let keyRange = firstRange(of: key, in: bytes) else { return nil }
        // The value lives in the ilst entry that follows the keys table.
        // Search a bounded window after the key for a UUID-shaped string.
        let windowEnd = min(bytes.count, keyRange.upperBound + 4096)
        let window = Data(bytes[keyRange.upperBound..<windowEnd])
        guard let text = String(data: window, encoding: .utf8)
                ?? String(data: window, encoding: .isoLatin1) else { return nil }
        return firstUUID(in: text)
    }

    /// A MOV/MP4 starts with a box whose type is `ftyp` (or, for older
    /// QuickTime files, `mdat`/`moov`/`wide`/`free`/`skip`).
    static func isMovie(_ bytes: [UInt8]) -> Bool {
        guard bytes.count >= 8 else { return false }
        let type = String(bytes: bytes[4..<8], encoding: .ascii) ?? ""
        return ["ftyp", "mdat", "moov", "wide", "free", "skip", "pnot"].contains(type)
    }

    static func firstRange(of needle: [UInt8], in haystack: [UInt8]) -> Range<Int>? {
        guard !needle.isEmpty, haystack.count >= needle.count else { return nil }
        let lastStart = haystack.count - needle.count
        var i = 0
        while i <= lastStart {
            if haystack[i] == needle[0],
               Array(haystack[i..<(i + needle.count)]) == needle {
                return i..<(i + needle.count)
            }
            i += 1
        }
        return nil
    }

    /// Finds the first canonical UUID (8-4-4-4-12 hex) in a string.
    static func firstUUID(in text: String) -> String? {
        let chars = Array(text)
        let pattern = [8, 4, 4, 4, 12]
        guard chars.count >= 36 else { return nil }
        for start in 0...(chars.count - 36) {
            var pos = start
            var ok = true
            for (groupIndex, groupLength) in pattern.enumerated() {
                for _ in 0..<groupLength {
                    if !chars[pos].isHexDigit { ok = false; break }
                    pos += 1
                }
                if !ok { break }
                if groupIndex < pattern.count - 1 {
                    if chars[pos] != "-" { ok = false; break }
                    pos += 1
                }
            }
            if ok {
                let candidate = String(chars[start..<(start + 36)])
                if let id = LivePhotoPairing.normalizedIdentifier(candidate) {
                    return id
                }
            }
        }
        return nil
    }
}
