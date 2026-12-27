extension OTS {

    static let differences: [Swift.String: Swift.String] = [
        "bad/003a9baf5665abc42fae0d7027718294601385b9.ttf":
            "The cmap segments are out of order, which the reader does not check.",
        "bad/01592f6b2f515888a44dc6311c481a57edf79644.ttf":
            "The damage is in a Graphite table (Sill), which the reader does not read.",
        "bad/024ad17b23e4298f1d80246b63d63d8e54c76e3d.ttf":
            "Some glyphs are too short: the font is read and those outlines refused.",
        "bad/0349e0140ce7dc311f52413dea38b8d64df5cd0c.ttf":
            "A cmap segment points outside its subtable: the reader gives those codes no glyph.",
        "bad/035341aa98a4342f18cf59d7332a77794c5a8923.ttf":
            "The damage is in a Graphite table (Sill), which the reader does not read.",
        "bad/08b3b69027fc071fa71910cc7857833b7e5f4534.ttf":
            "A cmap segment points outside its subtable: the reader gives those codes no glyph.",
        "bad/092da87de7e293efee8be43f531b5bf0612693a5.ttf":
            "The cmap maps codes past the glyph count, which the reader does not check.",
        "bad/0a85ab417c6726d99235a6f9aaaf4879f711f01b.ttf":
            "The damage is in a Graphite table (Sill), which the reader does not read.",
        "bad/0c60702ee5003855555fee931a2da7daa917a1ef.ttf":
            "A cmap subtable has no segments: the reader reads it as mapping nothing.",
        "bad/0da956a1d4dad2962619a3f0a1d87daa677ffcf5.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/13124b99e25a379efbdd1c3820b1484f842e1ad5.ttf":
            "The damage is in a Graphite table (Feat), which the reader does not read.",
        "bad/257a9ccbda162eec44796987d8e20fca32288029.otf":
            "The damage is in the COLR table, which the reader does not read.",
        "bad/2c0e35545cdb77c14e0ba9d2e05cb6ff616a4c24.ttf":
            "A composite nests deeper than maxp says. OTS accepts it too, raising the limit with a warning.",
        "bad/2eab0358ab4f3aa123df1c683a1a23d47f6c0f22.otf":
            "One glyph calls subroutines without end: the font is read and that outline refused. OTS accepts it too.",
        "bad/2f74c3cb404c60d9a46e883c88d6c10dc3562fad.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/33f430d6661b687d4449d0f0878da477a50f41c1.ttf":
            "The damage is in a Graphite table (Sill), which the reader does not read.",
        "bad/35159513f8d8422ff1a880a039ad68c857660cdd.ttf":
            "The cmap maps codes past the glyph count, which the reader does not check.",
        "bad/3b7eaf30cc528463aa344305b5ab9528e1bc3c15.ttf":
            "The damage is in a Graphite table (Feat), which the reader does not read.",
        "bad/41542b89c620cc3159dc2f29bd335d48136478da.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/47b556f393b0988cf320b165512a97a5da128f05.ttf":
            "The damage is in the GDEF table, which the reader does not read.",
        "bad/56d013275a9626c7b10b677fba1d5d4752eec51f.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/66803a29a4e2dc941921d82abf376857583b49db.ttf":
            "The damage is in a Graphite table (Feat), which the reader does not read.",
        "bad/692df3e4b35e0b83cc8991a19ae29e434e705124.ttf":
            "The cmap maps codes past the glyph count, which the reader does not check.",
        "bad/6c9c6a154c1551f1365a674d9fe1eaa0c5a0c24d.ttf":
            "Its glyphs call subroutines without end: the font is read and those outlines refused.",
        "bad/7ee3cdda8571ff1e51aa081825f72cd0a545e052.ttf":
            "It has no outline table: the font is read and every outline refused as absent.",
        "bad/927b4dc365aab682749294bc85bd195e4b74e034.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/9682ce841ae16214afca9b5e584162611f88dfff.ttf":
            "The damage is in a Graphite table (Feat), which the reader does not read.",
        "bad/975a2ba94ea4f520406e1dae2e99bd366b0b66c1.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/a53afc75de22a49c7eebf925b6f54e6dcf208900.ttf":
            "Glyph 14 names a component that does not exist: the font is read and that outline refused.",
        "bad/a80d45906af055b269d6e81eeae9e91d5c26ef27.ttf":
            "A table is not aligned to four bytes, which the reader does not require; the damaged outlines are refused.",
        "bad/a9a801b5149ecc0c9fe30db4beec2c511b0e3f71.ttf":
            "A cmap segment points outside its subtable: the reader gives those codes no glyph.",
        "bad/aaa547e080a88975362d55e3cc1e6c7c7f8b3aee.ttf":
            "A composite nests deeper than maxp says. OTS accepts it too, raising the limit with a warning.",
        "bad/af434603052be497e74415f2f160df0d6989aded.ttf":
            "The post table names a glyph string that does not exist: the reader does not read glyph names.",
        "bad/af7109c13a67bf110892429dfe658a8f62670ce1.ttf":
            "hhea counts 3617 metrics, more than there are glyphs: the reader reads them all.",
        "bad/b9a7339a1ff85286437d93e59df48cc35e5610d6.ttf":
            "The damage is in a Graphite table (Feat), which the reader does not read.",
        "bad/be0273f99f24ad982fd655cfa8e36b4a3048ee8c.ttf":
            "OTS accepts it too.",
        "bad/c6c0f06e6819b04a2eacca8e20dc0882a21bc312.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/ca0e0bca764d78f46d533b11bb66466f5b489220.otf":
            "The maxp table is damaged: the reader takes its glyph count alone.",
        "bad/ca5b8d77bb1f1a094cc0032e83487f3cde33a9d6.ttf":
            "The damage is in a Graphite table (Feat), which the reader does not read.",
        "bad/d052cc5e62def2facb5772d1b38112779539ef0a.otf":
            "Its CFF2 table is damaged: the reader does not read CFF2 and refuses its outlines.",
        "bad/d262af9b0b7836f7395ae8b1a4a37e38fa0ae6c3.ttf":
            "The damage is in a Graphite table (Feat), which the reader does not read.",
        "bad/eb44137aa49ccb9ea7aad127a8fdc6e155f20565.ttf":
            "The damage is in a Graphite table (Sill), which the reader does not read.",
        "bad/edaf09c932e0582b1473384f66d5571da752a4d2.otf":
            "The CFF table holds two fonts: the reader reads it only when an outline is asked, and takes the first.",
        "bad/f80571b9ef07ca19dee1978b1796a98672a9e381.otf":
            "The sfnt version does not fit its glyph data. OTS accepts it too, with a warning.",
        "good/02d99e81593bcabce56b6a589254e8bc77e00208.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/068aaf44acba22aa769fc7023b9b575fdf72c530.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/1232d0423fe3bb731faa3da008281ca030d3fe0a.woff":
            "A WOFF container: the reader reads the sfnt format alone.",
        "good/171ec9ef597e59a0f33cdeae1d4cf43af1d255ce.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/27f2cd91ff43713d977b2b253e82b8fcb781e674.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/38b9143c4dc96c7072207f97f256adda96d567b4.otf":
            "Glyph 16 calls subroutines past the work one glyph is allowed; OTS checks the program without running it.",
        "good/4c471c403831e131c7887e9e0b9a547495749579.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/611dc1a20537abb29791dfdbf12ecb48afd94f53.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/6d7ceee66a8d288d96ea235b1d642b75d96cafd5.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/84df123947f7f5f9a5456e755f91bef963b1dd7c.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/88ffc07c893a8e7d1f9622eaebd572d588fee7ea.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/89166e0ffdfdac0309d31012d1d5c1de8fe65a52.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/983fcc3c7f3bc7bf2063104d72d1b5d7589378d2.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/a64a622a50d6400592a9590c003afb02e9e4436d.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/bd4c6cd00c8b7de49831f2153414c49902da973c.ttf":
            "A font collection: the reader reads a single font.",
        "good/c7c0abafe42cda85913730dd6813223cbb5d57ae.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/e1d157dc9799a686992e5f6c150949fcf3d20ce0.otf":
            "Its outlines are CFF2, which the reader does not read.",
        "good/f681955b5a5f59517c3b66a9efa202ced7f99ae1.otf":
            "Its outlines are CFF2, which the reader does not read.",
    ]
}
