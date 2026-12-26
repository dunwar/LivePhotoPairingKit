import Foundation
import LivePhotoPairingKit

// livephoto-pair-check <still-image> <movie>
//
// Prints the content identifier found in each file and whether the two
// files will pair as one Live Photo in Photos. Exit code 0 when paired,
// 1 when not, 2 on usage or read errors.

let arguments = Array(CommandLine.arguments.dropFirst())
guard arguments.count == 2 else {
    FileHandle.standardError.write(Data("usage: livephoto-pair-check <still-image> <movie>\n".utf8))
    exit(2)
}

func read(_ path: String) -> Data {
    do {
        return try Data(contentsOf: URL(fileURLWithPath: path))
    } catch {
        FileHandle.standardError.write(Data("error: cannot read \(path): \(error.localizedDescription)\n".utf8))
        exit(2)
    }
}

let stillData = read(arguments[0])
let movieData = read(arguments[1])
let stillID = StillImageMetadata.contentIdentifier(in: stillData)
let movieID = MovieMetadata.contentIdentifier(in: movieData)

print("still: \(stillID ?? "(no content identifier)")")
print("movie: \(movieID ?? "(no content identifier)")")

switch LivePhotoPairing.verdict(stillIdentifier: stillID, movieIdentifier: movieID) {
case .matched(let identifier):
    print("paired: yes (\(identifier))")
    exit(0)
case .mismatched:
    print("paired: no (identifiers differ)")
    exit(1)
case .missingStillIdentifier:
    print("paired: no (still image has no identifier)")
    exit(1)
case .missingMovieIdentifier:
    print("paired: no (movie has no identifier)")
    exit(1)
case .missingBothIdentifiers:
    print("paired: no (neither file has an identifier)")
    exit(1)
}
