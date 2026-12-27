# iso-14496-22

Use this package when you need to read a TrueType or OpenType font: its metrics and character map, the outline of a glyph as curves, and the kerning between two glyphs.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/iso-14496-22", branch: "main")`
- `.product(name: "ISO 14496-22", package: "iso-14496-22")`
- `.product(name: "ISO 14496-22 Test Support", package: "iso-14496-22")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `ISO 14496-22` (library)
- `ISO 14496-22 Test Support` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### ISO_14496_22

- `ISO.14496.22` (enum)
- `ISO.14496.22.CFF` (struct)
- `ISO.14496.22.CmapTable` (struct)
- `ISO.14496.22.EncodingRecord` (struct)
- `ISO.14496.22.Fixed` (struct)
- `ISO.14496.22.Font` (typealias)
- `ISO.14496.22.FontFile` (struct)
- `ISO.14496.22.FontFile.ParsingError` (enum)
- `ISO.14496.22.FontSubsetter` (struct)
- `ISO.14496.22.FontSubsetter.Subset` (struct)
- `ISO.14496.22.FontSubsetter.SubsetError` (enum)
- `ISO.14496.22.GPOS` (struct)
- `ISO.14496.22.GPOS.Pair` (struct)
- `ISO.14496.22.GPOS.Value` (struct)
- `ISO.14496.22.GlyfTable` (struct)
- `ISO.14496.22.HeadTable` (struct)
- `ISO.14496.22.HeadTable.MacStyle` (struct)
- `ISO.14496.22.HeadTable.Options` (struct)
- `ISO.14496.22.HheaTable` (struct)
- `ISO.14496.22.HmtxTable` (struct)
- `ISO.14496.22.Kern` (struct)
- `ISO.14496.22.LocaTable` (struct)
- `ISO.14496.22.LongHorMetric` (struct)
- `ISO.14496.22.MaxpTable` (struct)
- `ISO.14496.22.NameID` (enum)
- `ISO.14496.22.NameRecord` (struct)
- `ISO.14496.22.NameTable` (struct)
- `ISO.14496.22.OS2` (struct)
- `ISO.14496.22.OS2.Embedding` (struct)
- `ISO.14496.22.OS2.Panose` (struct)
- `ISO.14496.22.OS2.Selection` (struct)
- `ISO.14496.22.Outline` (enum)
- `ISO.14496.22.Outline.Error` (enum)
- `ISO.14496.22.Outline.Error.Feature` (enum)
- `ISO.14496.22.PlatformID` (enum)
- `ISO.14496.22.PostTable` (struct)
- `ISO.14496.22.Tag` (struct)
- `ISO.14496.22.UnicodeEncodingID` (enum)
- `ISO.14496.22.Unit` (enum)
- `ISO.14496.22.WindowsEncodingID` (enum)

### ISO_14496_22_Test_Support

- `ISO.14496.22.Sketch` (struct)
