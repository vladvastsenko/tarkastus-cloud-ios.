import Foundation

enum CloudReportSearch {
    static func normalize(_ value: String) -> String {
        value.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
    }
    static func matches(_ query: String, fields: [String]) -> Bool {
        let haystack = normalize(fields.joined(separator: " "))
        return normalize(query).split(separator: " ").allSatisfy { haystack.contains($0) }
    }
    static func dateFields(_ value: String) -> [String] {
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.calendar = Calendar(identifier: .gregorian)
        parser.timeZone = TimeZone(secondsFromGMT: 0)
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: value) else { return [value] }
        return [value] + ["d.M.yyyy", "dd.MM.yyyy", "dd/MM/yyyy"].map {
            parser.dateFormat = $0
            return parser.string(from: date)
        }
    }
    static func title(_ language: String) -> String {
        let codes = ["en","fi","sv","nb","da","et","lv","lt","ru","de","fr","es","it","pl","nl","pt","cs","sk","hu","ro","bg","hr","sl","el","uk"]
        let labels = ["Search","Haku","Sök","Søk","Søg","Otsi","Meklēt","Ieškoti","Поиск","Suchen","Rechercher","Buscar","Cerca","Szukaj","Zoeken","Pesquisar","Hledat","Hľadať","Keresés","Caută","Търсене","Pretraži","Iskanje","Αναζήτηση","Пошук"]
        return labels[codes.firstIndex(of: language) ?? 0]
    }
}
