import Foundation

/// Extracts the Live Photo content identifier from a still image.
///
/// JPEG files carry XMP in an APP1 segment introduced by the namespace
/// string `http://ns.adobe.com/xap/1.0/`. HEIC files carry the same XMP
/// packet as an item in the file; for those we fall back to scanning for
/// the XMP packet directly. In both cases the identifier is the text of
/// the `apple-fi:ContentIdentifier` element (an attribute form is also
/// accepted, as some writers emit it that way).
public enum StillImageMetadata {

    private static let xmpHeader = Array("http://ns.adobe.com/xap/1.0/\u{0}".utf8)

    public static func contentIdentifier(in data: Data) -> String? {
        if let xmp = xmpPacket(inJPEG: data), let id = identifier(inXMP: xmp) {
            return id
        }
        // HEIC and other containers: the XMP packet is stored verbatim,
        // so scan the raw bytes for the identifier element.
        if let text = String(data: data, encoding: .utf8) ?? latin1String(data) {
            return identifier(inXMP: text)
        }
        return nil
    }

    /// Returns the XMP packet of a JPEG, or `nil` if the data is not a
    /// JPEG or carries no XMP APP1 segment.
    static func xmpPacket(inJPEG data: Data) -> String? {
        let bytes = [UInt8](data)
        guard bytes.count > 4, bytes[0] == 0xFF, bytes[1] == 0xD8 else { return nil }
        var offset = 2
        while offset + 4 <= bytes.count {
            guard bytes[offset] == 0xFF else { return nil }
            let marker = bytes[offset + 1]
            // Standalone markers without a length field.
            if marker == 0xD8 || marker == 0x01 || (0xD0...0xD7).contains(marker) {
                offset += 2
                continue
            }
            if marker == 0xDA { return nil } // start of scan: metadata is over
            let length = (Int(bytes[offset + 2]) << 8) | Int(bytes[offset + 3])
            guard length >= 2, offset + 2 + length <= bytes.count else { return nil }
            let payloadStart = offset + 4
            let payloadEnd = offset + 2 + length
            if marker == 0xE1, payloadEnd - payloadStart > xmpHeader.count,
               Array(bytes[payloadStart..<(payloadStart + xmpHeader.count)]) == xmpHeader {
                let packet = Data(bytes[(payloadStart + xmpHeader.count)..<payloadEnd])
                return String(data: packet, encoding: .utf8) ?? latin1String(packet)
            }
            offset += 2 + length
        }
        return nil
    }

    /// Finds `ContentIdentifier` in an XMP packet, element or attribute form.
    static func identifier(inXMP xmp: String) -> String? {
        if let range = xmp.range(of: "ContentIdentifier>") {
            let rest = xmp[range.upperBound...]
            if let end = rest.firstIndex(of: "<") {
                return LivePhotoPairing.normalizedIdentifier(String(rest[..<end]))
            }
        }
        if let range = xmp.range(of: "ContentIdentifier=\"") {
            let rest = xmp[range.upperBound...]
            if let end = rest.firstIndex(of: "\"") {
                return LivePhotoPairing.normalizedIdentifier(String(rest[..<end]))
            }
        }
        return nil
    }

    private static func latin1String(_ data: Data) -> String? {
        String(data: data, encoding: .isoLatin1)
    }
}
