import Foundation
@main struct CloudReportSearchTests {
    static func main() {
        let fields = ["Äänekoski", "Квартира 12", "Matti", "Customer"] + CloudReportSearch.dateFields("2026-12-15")
        precondition(CloudReportSearch.matches("  квартира   AANEKOSKI ", fields: fields))
        precondition(CloudReportSearch.matches("15.12.2026 matti", fields: fields))
        precondition(CloudReportSearch.matches("15/12/2026", fields: fields))
        precondition(CloudReportSearch.matches("", fields: fields))
        precondition(!CloudReportSearch.matches("unrelated", fields: fields))
        precondition(CloudCollectionPagination.startPages([2, 4, 1]) == [3, 5, 9])
        precondition(CloudCollectionPagination.startPages(Array(repeating: 1, count: 21))?.first == 4)
        precondition(CloudCollectionPagination.startPages([0, 1]) == nil)
        precondition(CloudCollectionPagination.startPages([500, 1]) == nil)
        print("Cloud archive search and collection pagination tests passed")
    }
}
