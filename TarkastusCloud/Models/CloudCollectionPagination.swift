import Foundation
enum CloudCollectionPagination {
    static let rowsPerPage = 20
    static func frontPages(_ count: Int) -> Int {
        1 + (count + rowsPerPage - 1) / rowsPerPage
    }
    static func startPages(_ counts: [Int]) -> [Int]? {
        guard !counts.isEmpty, counts.count <= 100, counts.allSatisfy({ (1...500).contains($0) }),
              counts.reduce(0, +) + frontPages(counts.count) <= 500 else { return nil }
        var page = frontPages(counts.count) + 1
        return counts.map { count in
            defer { page += count }
            return page
        }
    }
}
