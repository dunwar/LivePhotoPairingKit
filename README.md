# LivePhotoPairingKit

Inspect whether a still image and a movie will pair as one Apple Live Photo.

A Live Photo is two files — a still image (JPEG/HEIC) and a short movie
(MOV/MP4) — that Photos only treats as one item when both carry the same
content identifier:

- the still image stores it in its XMP packet as `apple-fi:ContentIdentifier`;
- the movie stores it in QuickTime metadata under
  `com.apple.quicktime.content.identifier`.

When the identifiers are missing or differ, the pair silently splits into a
separate photo and video. LivePhotoPairingKit extracts both identifiers and
tells you which case you are in. It is Foundation-only, reads metadata only,
and never modifies either file.

## Usage

```swift
import LivePhotoPairingKit

let verdict = LivePhotoPairing.check(stillImageData: stillData, movieData: movieData)
switch verdict {
case .matched(let identifier):
    print("Paired: \(identifier)")
case .mismatched(let still, let movie):
    print("Identifiers differ: still \(still), movie \(movie)")
case .missingStillIdentifier:
    print("The still image has no content identifier")
case .missingMovieIdentifier:
    print("The movie has no content identifier")
case .missingBothIdentifiers:
    print("Neither file has a content identifier")
}
```

Extract identifiers individually with
`StillImageMetadata.contentIdentifier(in:)` and
`MovieMetadata.contentIdentifier(in:)`, generate a fresh pairing identifier
with `LivePhotoPairing.makeIdentifier()`, and build the still-image XMP
fragment with `LivePhotoPairing.xmpPacket(identifier:)`.

## Command line

```sh
swift run livephoto-pair-check IMG_0001.JPG IMG_0001.MOV
# still: 3F2504E0-4F89-41D3-9A0C-0305E82C3301
# movie: 3F2504E0-4F89-41D3-9A0C-0305E82C3301
# paired: yes (3F2504E0-4F89-41D3-9A0C-0305E82C3301)
```

Exit code is `0` when paired, `1` when not, `2` on usage or read errors.

## Installation

```swift
dependencies: [
    .package(url: "https://github.com/dunwar/LivePhotoPairingKit.git", from: "1.0.0")
]
```

## About

Maintained by Jimmy, who also builds
[LivePhotoPro](https://livephotopro.com/video-to-live-photo) — a free,
in-browser video to Live Photo converter that runs entirely on your device.

## License

MIT. See [LICENSE](LICENSE).
