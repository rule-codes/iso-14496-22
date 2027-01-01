extension ISO.`14496`.`22`.CFF {

    enum Version: Int {

        case one = 1

        case two
    }
}

extension ISO.`14496`.`22`.CFF.Version {

    var stackLimit: Int {
        switch self {
        case .one: 48
        case .two: 513
        }
    }
}
