#if os(macOS) || os(Linux) || os(Windows)
    import Byte
    import ISO_14496_22
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite
    struct `OTS Tests` {

        @Test
        func `The corpus holds every font that is listed as different`() throws {
            let names = try Set(OTS.fonts.get().map(\.testDescription))
            #expect(names.count == 237)
            #expect(Set(OTS.differences.keys).subtracting(names).isEmpty)
        }

        @Test(.hang, arguments: try OTS.fonts.get())
        func `A good font is read and a bad one refused, or its difference has a reason`(font: OTS.Font) throws {
            let data = try font.data()
            try #require(!data.isEmpty)
            let differs: Bool
            do {
                let read = try ISO.`14496`.`22`.FontFile(data: data)
                let outlines = Self.walk(read)
                differs = font.kind == .bad || !outlines
            } catch {
                differs = font.kind == .good
            }
            #expect(differs == (OTS.differences[font.testDescription] != nil))
        }
    }

    extension `OTS Tests` {

        static func walk(_ font: ISO.`14496`.`22`.FontFile) -> Bool {
            var outlines = true
            for glyph in 0..<font.numGlyphs {
                do {
                    _ = try font.outline(for: glyph)
                } catch {
                    outlines = false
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
            return outlines
        }
    }
#endif
