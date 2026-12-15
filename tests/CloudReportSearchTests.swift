import Foundation
@main struct CloudReportSearchTests {
    static func main() {
        let fields = ["Äänekoski", "Квартира 12", "Matti", "Customer"] + CloudReportSearch.dateFields("2026-12-15")
        precondition(CloudReportSearch.matches("  квартира   AANEKOSKI ", fields: fields))
        precondition(CloudReportSearch.matches("15.12.2026 matti", fields: fields))
        precondition(CloudReportSearch.matches("15/12/2026", fields: fields))
        precondition(CloudReportSearch.matches("", fields: fields))
        precondition(!CloudReportSearch.matches("unrelated", fields: fields))
        print("Cloud archive search tests passed")
    }
}
