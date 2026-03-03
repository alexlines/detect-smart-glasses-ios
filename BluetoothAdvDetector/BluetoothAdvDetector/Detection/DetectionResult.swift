enum DetectionResult: Equatable {
    case match(companyID: CompanyID, rssi: Int)
    case belowThreshold(companyID: CompanyID, rssi: Int, threshold: Int)
    case noCompanyID
    case unknownCompanyID(companyID: CompanyID)
}
