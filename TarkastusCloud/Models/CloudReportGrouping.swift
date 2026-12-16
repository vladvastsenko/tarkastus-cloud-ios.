import Foundation

/// A display/index lens only. Report IDs, directory links and PDF paths are never rewritten.
struct CloudReportGroupKey: Codable, Hashable {
    enum Client: Codable, Hashable { case registered(String), manual(String), unassigned }
    enum Site: Codable, Hashable { case registered(String), manual(String, String), unassigned }
    let client: Client
    let site: Site
}
enum CloudBackupScope: Codable, Hashable {
    case all, client(CloudReportGroupKey.Client), site(CloudReportGroupKey)
    func contains(_ key: CloudReportGroupKey) -> Bool {
        switch self {
        case .all: return true
        case .client(let client): return key.client == client
        case .site(let group): return key == group
        }
    }
}

struct CloudReportGrouping {
    struct Fields {
        var customerID, customerName, siteID, siteName, siteAddress: String
        init(_ report: GeneralInspectionReport) {
            (customerID, customerName, siteID, siteName, siteAddress) =
                (report.customerId, report.customerName, report.siteId, report.siteName, report.siteAddress)
        }
        init(_ report: InspectionReport) {
            (customerID, customerName, siteID, siteName, siteAddress) =
                (report.customerId, report.customerName, report.siteId, report.siteName, report.siteAddress)
        }
    }
    let customers: [CustomerProfile]
    let sites: [CustomerSite]
    init(_ archive: LocalArchive) { customers = archive.customers; sites = archive.sites }
    private func normalized(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
            .precomposedStringWithCanonicalMapping.lowercased()
    }
    func key(_ fields: Fields) -> CloudReportGroupKey {
        let client: CloudReportGroupKey.Client
        let inferredSiteOwner = sites.first { $0.id == fields.siteID && !fields.siteID.isEmpty }?.customerId
        if !fields.customerID.isEmpty { client = .registered(fields.customerID) }
        else if let inferredSiteOwner, !inferredSiteOwner.isEmpty { client = .registered(inferredSiteOwner) }
        else {
            let name = normalized(fields.customerName)
            let matches = customers.filter { !name.isEmpty && normalized($0.name) == name }
            if matches.count == 1 { client = .registered(matches[0].id) }
            else { client = name.isEmpty || !matches.isEmpty ? .unassigned : .manual(name) }
        }
        if !fields.siteID.isEmpty {
            // An inconsistent explicit site link must not blend into either real object.
            if let inferredSiteOwner, client != .registered(inferredSiteOwner) {
                return .init(client: client, site: .unassigned)
            }
            return .init(client: client, site: .registered(fields.siteID))
        }
        let name = normalized(fields.siteName), address = normalized(fields.siteAddress)
        guard !name.isEmpty || !address.isEmpty else { return .init(client: client, site: .unassigned) }
        let matching = sites.filter {
            client == .registered($0.customerId) &&
            (name.isEmpty || normalized($0.name) == name) &&
            (address.isEmpty || normalized($0.address) == address)
        }
        if matching.count == 1 { return .init(client: client, site: .registered(matching[0].id)) }
        if matching.count > 1 { return .init(client: client, site: .unassigned) }
        return .init(client: client, site: .manual(name, address))
    }
    func clientLabel(_ key: CloudReportGroupKey.Client, sample: Fields, language: String) -> String {
        if case .registered(let id) = key, let name = customers.first(where: { $0.id == id })?.name, !name.isEmpty { return name }
        if key != .unassigned && !sample.customerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return sample.customerName }
        return CloudGroupWords.text(.noClient, language)
    }
    func siteLabel(_ key: CloudReportGroupKey.Site, sample: Fields, language: String) -> String {
        let names: [String]
        if case .registered(let id) = key, let site = sites.first(where: { $0.id == id }) { names = [site.name, site.address] }
        else if key == .unassigned { return CloudGroupWords.text(.noSite, language) }
        else { names = [sample.siteName, sample.siteAddress] }
        let title = names.filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.joined(separator: " · ")
        return title.isEmpty ? CloudGroupWords.text(.noSite, language) : title
    }
    struct Group<T>: Identifiable {
        let key: CloudReportGroupKey
        let sample: Fields
        let rows: [T]
        var id: CloudReportGroupKey { key }
    }
    func groups<T>(_ values: [T], fields: (T) -> Fields) -> [Group<T>] {
        var clientOrder: [CloudReportGroupKey.Client] = []
        var keysByClient: [CloudReportGroupKey.Client: [CloudReportGroupKey]] = [:]
        var rows: [CloudReportGroupKey: [T]] = [:]
        for value in values {
            let group = key(fields(value))
            if rows[group] == nil {
                if keysByClient[group.client] == nil { clientOrder.append(group.client) }
                keysByClient[group.client, default: []].append(group)
            }
            rows[group, default: []].append(value)
        }
        return clientOrder.flatMap { keysByClient[$0] ?? [] }.compactMap { key in
            guard let group = rows[key], let first = group.first else { return nil }
            return Group(key: key, sample: fields(first), rows: group)
        }
    }
}
