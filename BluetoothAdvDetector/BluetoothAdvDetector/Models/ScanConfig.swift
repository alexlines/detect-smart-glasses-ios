struct ScanConfig: Equatable {
    var rssiThreshold: Int
    var targetCompanyIDs: Set<CompanyID>
    var allowDuplicates: Bool

    static let `default` = ScanConfig(
        rssiThreshold: -75,
        targetCompanyIDs: CompanyID.targets,
        allowDuplicates: false
    )
}
