#if os(macOS) || os(Linux) || os(Windows)
    import Byte
    import ISO_14496_22
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite
    struct `OTS Tests` {

        @Test(.hang)
        func `A good font is read and a bad one refused, whole or in an outline, but for the differences counted here`() async throws {
            let fonts = try OTS.fonts.get()
            var counts: [Difference: Int] = [:]
            var read: Set<Swift.String> = []
            var unexplained: [Swift.String] = []
            let results = try await withThrowingTaskGroup(of: (OTS.Font, [Byte], Set<Refusal>).self) { group in
                for font in fonts {
                    group.addTask { @concurrent in
                        let data = try font.data()
                        return (font, data, Self.refusals(of: data))
                    }
                }
                return try await group.reduce(into: []) { $0.append($1) }
            }
            for (font, data, refusals) in results {
                try #require(!data.isEmpty)
                if let difference = Difference(data: data, refusals: refusals, kind: font.kind) {
                    counts[difference, default: 0] += 1
                } else if font.kind == .bad, refusals.isEmpty {
                    read.insert(font.name)
                } else if font.kind == .good, !refusals.isEmpty {
                    unexplained.append("\(font.name): \(refusals)")
                }
            }
            #expect(fonts.count == 237)
            #expect(unexplained == [])
            #expect(counts == [.container: 1, .budget: 1])
            #expect(
                read == [
                    "1ef2c4e95428d382ed8653c6657bdb66eb0f415d.ttf", "257a9ccbda162eec44796987d8e20fca32288029.otf",
                    "2c0e35545cdb77c14e0ba9d2e05cb6ff616a4c24.ttf", "2f74c3cb404c60d9a46e883c88d6c10dc3562fad.otf",
                    "41542b89c620cc3159dc2f29bd335d48136478da.otf", "47b556f393b0988cf320b165512a97a5da128f05.ttf",
                    "927b4dc365aab682749294bc85bd195e4b74e034.otf", "975a2ba94ea4f520406e1dae2e99bd366b0b66c1.otf",
                    "aaa547e080a88975362d55e3cc1e6c7c7f8b3aee.ttf", "be0273f99f24ad982fd655cfa8e36b4a3048ee8c.ttf",
                    "d052cc5e62def2facb5772d1b38112779539ef0a.otf", "eb44137aa49ccb9ea7aad127a8fdc6e155f20565.ttf",
                    "edaf09c932e0582b1473384f66d5571da752a4d2.otf", "f457d1f9504dbf206f50ea8ae7ab1bc4c51b95c0.ttc",
                    "f80571b9ef07ca19dee1978b1796a98672a9e381.otf",
                ]
            )
        }
    }

    extension `OTS Tests` {

        enum Difference {
            case container
            case budget

            init?(data: [Byte], refusals: Set<Refusal>, kind: OTS.Kind) {
                let signature = Swift.String(decoding: data.prefix(4).map(\.underlying), as: UTF8.self)
                switch refusals {
                case [.file] where kind == .good && signature == "wOFF": self = .container
                case [.outline(.budget)] where kind == .good: self = .budget
                default: return nil
                }
            }
        }

        enum Refusal: Hashable {
            case file
            case outline(ISO.`14496`.`22`.Outline.Error)
        }

        static func refusals(of data: [Byte]) -> Set<Refusal> {
            do throws(ISO.`14496`.`22`.FontFile.ParsingError) {
                guard data.starts(with: Build.bytes(Build.tag("ttcf"))) else {
                    return walk(try ISO.`14496`.`22`.FontFile(data: data))
                }
                var refusals: Set<Refusal> = []
                for member in try ISO.`14496`.`22`.FontCollection(data: data).fonts {
                    refusals.formUnion(walk(try ISO.`14496`.`22`.FontFile(member)))
                }
                return refusals
            } catch {
                return [.file]
            }
        }
    }

    extension `OTS Tests` {

        static func walk(_ font: ISO.`14496`.`22`.FontFile) -> Set<Refusal> {
            var refusals: Set<Refusal> = []
            for glyph in 0..<font.numGlyphs {
                do throws(ISO.`14496`.`22`.Outline.Error) {
                    _ = try font.outline(for: glyph)
                } catch {
                    refusals.insert(.outline(error))
                }
            }
            let pairs = min(font.numGlyphs, 64)
            for left in 0..<pairs {
                for right in 0..<pairs {
                    do {
                        _ = try font.kerning(left: left, right: right)
                    } catch {}
                }
            }
            let characters = font.cmap.unicodeMapping.keys.sorted().prefix(40).compactMap { Unicode.Scalar($0).map(Character.init) }
            do {
                _ = try ISO.`14496`.`22`.FontSubsetter(fontFile: font).subset(characters: Set(characters))
            } catch {}
            return refusals
        }
    }
#endif
