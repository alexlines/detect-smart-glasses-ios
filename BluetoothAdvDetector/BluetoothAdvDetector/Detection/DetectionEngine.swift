enum DetectionEngine {
    static func evaluate(companyID: CompanyID?, rssi: Int, config: ScanConfig) -> DetectionResult {
        guard let cid = companyID else {
            return .noCompanyID
        }
        guard config.targetCompanyIDs.contains(cid) else {
            return .unknownCompanyID(companyID: cid)
        }
        guard rssi >= config.rssiThreshold else {
            return .belowThreshold(companyID: cid, rssi: rssi, threshold: config.rssiThreshold)
        }
        return .match(companyID: cid, rssi: rssi)
    }
}
