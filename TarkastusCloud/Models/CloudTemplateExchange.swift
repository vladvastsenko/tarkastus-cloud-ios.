import Foundation

// Android CustomTemplateTransfer.kt wire format, version 1. No document data,
// credentials, image files or personal settings are included.
struct CloudTemplateExchange: Codable {
    static let maximumBytes = 5_000_000
    var version = 1
    var templates: [Template]
    struct Template: Codable {
        var id: String
        var title: String
        var sections: [Section]
    }
    struct Section: Codable {
        var id: String
        var title: String
        var fields: [Field]
    }
    struct Field: Codable {
        var id: String
        var label: String
        var kind: String
        var required: Bool
        var options: [String]
        var defaultValue: String
        var photoColumns: Int
        var photoRows: Int
        var separatePhotoPages: Bool
    }
    enum ExchangeError: Error { case invalid, tooLarge }
    static func decode(_ data: Data) throws -> CloudTemplateExchange {
        guard data.count <= maximumBytes else { throw ExchangeError.tooLarge }
        let value = try JSONDecoder().decode(Self.self, from: data)
        try value.validate()
        return value
    }
    func encode() throws -> Data {
        try validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let bytes = try encoder.encode(self)
        guard bytes.count <= Self.maximumBytes else { throw ExchangeError.tooLarge }
        return bytes
    }
    func validate() throws {
        guard version == 1, templates.count <= 1000 else { throw ExchangeError.invalid }
        for t in templates {
            guard !t.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  Set(t.sections.map(\.id)).count == t.sections.count else { throw ExchangeError.invalid }
            let fields = t.sections.flatMap(\.fields)
            guard Set(fields.map(\.id)).count == fields.count else { throw ExchangeError.invalid }
            for f in fields {
                guard let kind = Self.localKind(f.kind),
                      (1...4).contains(f.photoColumns), (1...6).contains(f.photoRows) else { throw ExchangeError.invalid }
                let normalized = f.options.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
                guard normalized.allSatisfy({ !$0.contains("\n") && !$0.contains("\r") }),
                      Set(normalized).count == normalized.count else { throw ExchangeError.invalid }
                if kind == .table && normalized.count > 12 { throw ExchangeError.invalid }
                if kind == .dateTime && !f.defaultValue.isEmpty && Self.androidDate(f.defaultValue) == nil {
                    throw ExchangeError.invalid
                }
            }
        }
    }
    static func localKind(_ raw: String) -> CloudFieldKind? {
        raw == "TEXT" ? .shortText : CloudFieldKind(rawValue: raw)
    }
    static func wireKind(_ kind: CloudFieldKind) -> String {
        kind == .shortText ? "TEXT" : kind.rawValue
    }
    private static func localDateFormatter(_ seconds: Bool = false) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = seconds ? "yyyy-MM-dd HH:mm:ss" : "yyyy-MM-dd HH:mm"
        f.isLenient = false
        return f
    }
    static func androidDate(_ value: String) -> Date? {
        localDateFormatter().date(from: value) ?? localDateFormatter(true).date(from: value)
    }
    static func makeTemplate(id: String, title: String, sections: [CloudCustomSection]) -> Template {
        Template(id: id, title: title, sections: sections.map { s in
            Section(id: s.id, title: s.title, fields: s.fields.map { f in
                var defaultValue = f.value
                switch f.kind {
                case .photos, .signature, .heading, .table: defaultValue = ""
                case .dateTime:
                    if let date = ISO8601DateFormatter().date(from: f.value) {
                        defaultValue = localDateFormatter().string(from: date)
                    }
                default: break
                }
                return Field(id: f.id, label: f.label, kind: wireKind(f.kind), required: f.required,
                             options: f.options, defaultValue: defaultValue, photoColumns: f.gridColumns,
                             photoRows: f.gridRows, separatePhotoPages: f.separatePhotoPages ?? false)
            })
        })
    }
    static func localSections(_ template: Template) throws -> [CloudCustomSection] {
        try Self(templates: [template]).validate()
        return try template.sections.map { s in
            let fields = try s.fields.map { f -> CloudCustomField in
                guard let kind = localKind(f.kind) else { throw ExchangeError.invalid }
                var value = f.defaultValue
                var rows: [[String]] = []
                if kind == .dateTime, let date = androidDate(value) {
                    value = ISO8601DateFormatter().string(from: date)
                }
                if kind == .table {
                    if !value.isEmpty {
                        guard let data = value.data(using: .utf8),
                              let decoded = try? JSONDecoder().decode([[String]].self, from: data) else { throw ExchangeError.invalid }
                        rows = decoded
                    }
                    value = ""
                }
                if [.heading, .photos, .signature].contains(kind) { value = "" }
                return CloudCustomField(id: f.id, label: f.label, kind: kind, required: f.required,
                    optionText: f.options.joined(separator: "\n"), value: value, attachments: [], rows: rows,
                    photoColumns: f.photoColumns, photoRows: f.photoRows, separatePhotoPages: f.separatePhotoPages)
            }
            return CloudCustomSection(id: s.id, title: s.title, fields: fields)
        }
    }
}
