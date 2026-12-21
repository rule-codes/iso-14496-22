# iso-14496-22

Use this package when you need to read a TrueType or OpenType font: its metrics and character map, the outline of a glyph as curves, and the kerning between two glyphs.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/iso-14496-22", branch: "main")`
- `.product(name: "ISO 14496-22", package: "iso-14496-22")`
- `.product(name: "ISO 14496-22 Test Support", package: "iso-14496-22")`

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

- `ISO.1449622` (enum)
- `ISO.1449622.CFF` (struct)
- `ISO.1449622.CmapTable` (struct)
- `ISO.1449622.EncodingRecord` (struct)
- `ISO.1449622.Fixed` (struct)
- `ISO.1449622.Font` (typealias)
- `ISO.1449622.FontFile` (struct)
- `ISO.1449622.FontFile.ParsingError` (enum)
- `ISO.1449622.FontSubsetter` (struct)
- `ISO.1449622.FontSubsetter.Subset` (struct)
- `ISO.1449622.FontSubsetter.SubsetError` (enum)
- `ISO.1449622.GPOS` (struct)
- `ISO.1449622.GPOS.Pair` (struct)
- `ISO.1449622.GPOS.Value` (struct)
- `ISO.1449622.GlyfTable` (struct)
- `ISO.1449622.HeadTable` (struct)
- `ISO.1449622.HeadTable.MacStyle` (struct)
- `ISO.1449622.HeadTable.Options` (struct)
- `ISO.1449622.HheaTable` (struct)
- `ISO.1449622.HmtxTable` (struct)
- `ISO.1449622.Kern` (struct)
- `ISO.1449622.LocaTable` (struct)
- `ISO.1449622.LongHorMetric` (struct)
- `ISO.1449622.MaxpTable` (struct)
- `ISO.1449622.NameID` (enum)
- `ISO.1449622.NameRecord` (struct)
- `ISO.1449622.NameTable` (struct)
- `ISO.1449622.OS2` (struct)
- `ISO.1449622.OS2.Embedding` (struct)
- `ISO.1449622.OS2.Panose` (struct)
- `ISO.1449622.OS2.Selection` (struct)
- `ISO.1449622.Outline` (enum)
- `ISO.1449622.Outline.Error` (enum)
- `ISO.1449622.Outline.Error.Feature` (enum)
- `ISO.1449622.PlatformID` (enum)
- `ISO.1449622.PostTable` (struct)
- `ISO.1449622.Tag` (struct)
- `ISO.1449622.UnicodeEncodingID` (enum)
- `ISO.1449622.Unit` (enum)
- `ISO.1449622.WindowsEncodingID` (enum)

### ISO_14496_22_Test_Support

- `ISO.1449622.Sketch` (struct)
