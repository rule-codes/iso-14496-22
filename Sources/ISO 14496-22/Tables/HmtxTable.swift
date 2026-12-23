extension ISO.`14496`.`22` {
    public struct HmtxTable: Sendable, Equatable {
        public let hMetrics: [LongHorMetric]

        public let leftSideBearings: [Int16]

        public let numberOfHMetrics: UInt16

        public init(hMetrics: [LongHorMetric], leftSideBearings: [Int16], numberOfHMetrics: UInt16) {
            self.hMetrics = hMetrics
            self.leftSideBearings = leftSideBearings
            self.numberOfHMetrics = numberOfHMetrics
        }
    }
}

extension ISO.`14496`.`22`.HmtxTable {
    public func advanceWidth(for glyphIndex: UInt16) -> UInt16 {
        let index = Int(glyphIndex)
        if index < hMetrics.count {
            return hMetrics[index].advanceWidth
        } else if let last = hMetrics.last {
            return last.advanceWidth
        }
        return 0
    }

    public func leftSideBearing(for glyphIndex: UInt16) -> Int16 {
        let index = Int(glyphIndex)
        if index < hMetrics.count {
            return hMetrics[index].leftSideBearing
        } else {
            let lsbIndex = index - hMetrics.count
            if lsbIndex < leftSideBearings.count {
                return leftSideBearings[lsbIndex]
            }
        }
        return 0
    }
}

extension ISO.`14496`.`22`.HmtxTable: Swift.Hashable {}
