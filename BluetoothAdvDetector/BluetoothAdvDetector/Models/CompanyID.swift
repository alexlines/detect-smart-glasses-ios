struct CompanyID: Hashable, CustomStringConvertible {
    let rawValue: UInt16

    var description: String { String(format: "0x%04X", rawValue) }

    static let targets: Set<CompanyID> = [
        CompanyID(rawValue: 0x01AB),
        CompanyID(rawValue: 0x058E),
        CompanyID(rawValue: 0x0D53),
    ]
}
