#if os(macOS) || os(Linux) || os(Windows)
    import Byte
    import File_System
    import Process
    import Testing

    enum OTS {

        static let commit = "a87547d323c6a1db59ea061d27ce61b0d4a95324"

        static let address = "https://github.com/khaledhosny/ots"

        static let copied: Set<Swift.String> = [
            "942fab6918c0dc9bf59f62ab15e3fd38736bbe8d.ttf",
            "aabe188315aa874a8e3ad3531efd3f62de10c67e.ttf",
            "e502b70bfa49d3f497b2a15093a3765e29ccfdcc.ttf",
        ]

        static let fonts: Result<[Font], Failure> = Result { () throws(Failure) in try listed() }
    }

    extension OTS {

        enum Kind: Swift::String {
            case good
            case bad
        }

        struct Font: Sendable, CustomTestStringConvertible {

            let kind: Kind

            let name: Swift.String

            let directory: Swift.String

            var testDescription: Swift.String { "\(kind)/\(name)" }

            func data() throws -> [Byte] {
                try File.Directory(validating: directory).files()
                    .first { "\($0.name)" == name }
                    .map { try $0.read.bytes() }
                    ?? []
            }
        }

        enum Failure: Swift::Error {
            case git([Swift.String], Swift.String)
            case list(Swift.String)
        }
    }

    extension OTS {

        private static func git(_ arguments: [Swift.String]) throws(Failure) {
            let output: Process.Output
            do {
                output = try Process.Spawn.run(.init(executable: "git", arguments: arguments))
            } catch {
                throw .git(arguments, "\(error)")
            }
            guard output.status == .exited(code: 0) else { throw .git(arguments, "\(output.status)") }
        }

        private static func listed() throws(Failure) -> [Font] {
            let package = #filePath.split(separator: "/", omittingEmptySubsequences: false).dropLast(3).joined(separator: "/")
            let checkout = "\(package)/.build/ots-\(commit)"
            try git(["init", "--quiet", checkout])
            try git(["-C", checkout, "config", "remote.origin.url", address])
            try git(["-C", checkout, "sparse-checkout", "set", "--no-cone", "/tests/fonts/good/", "/tests/fonts/bad/"])
            try git(["-C", checkout, "fetch", "--quiet", "--depth", "1", "--filter=blob:none", "origin", commit])
            try git(["-C", checkout, "checkout", "--quiet", "--force", commit])

            var fonts: [Font] = []
            for kind in [Kind.good, .bad] {
                let directory = "\(checkout)/tests/fonts/\(kind)"
                let names: [Swift.String]
                do {
                    names = try File.Directory(validating: directory).files().map { "\($0.name)" }
                } catch {
                    throw .list("\(directory): \(error)")
                }
                for name in names.sorted() {
                    let place = copied.contains(name) ? "\(package)/Tests/Fixtures/ots" : directory
                    fonts.append(Font(kind: kind, name: name, directory: place))
                }
            }
            return fonts
        }
    }
#endif
