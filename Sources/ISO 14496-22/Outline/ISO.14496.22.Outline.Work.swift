extension ISO.`14496`.`22`.Outline {

    struct Work {

        private var spent = 0
    }
}

extension ISO.`14496`.`22`.Outline.Work {

    static let limit = 1 << 18

    mutating func spend(_ amount: Int = 1) throws(ISO.`14496`.`22`.Outline.Error) {
        spent += amount
        guard spent <= Self.limit else { throw .budget }
    }
}
