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
        var customerID, customerName, manuallyEnteredCustomer, siteID, siteName, siteAddress: String
        init(_ report: GeneralInspectionReport) {
            (customerID, customerName, manuallyEnteredCustomer, siteID, siteName, siteAddress) =
                (report.customerId, report.customerName, report.clientOrRepresentative, report.siteId, report.siteName, report.siteAddress)
        }
        init(_ report: InspectionReport) {
            (customerID, customerName, manuallyEnteredCustomer, siteID, siteName, siteAddress) =
                (report.customerId, report.customerName, report.clientOrRepresentative, report.siteId, report.siteName, report.siteAddress)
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
            else if !matches.isEmpty { client = .unassigned }
            else {
                // In this editor the free-text field is explicitly labeled Customer
                // (Tilaaja). A typed value may group manual records but never links a
                // directory customer or uses inspector data.
                let manual = name.isEmpty ? normalized(fields.manuallyEnteredCustomer) : name
                client = manual.isEmpty ? .unassigned : .manual(manual)
            }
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
        if case .registered(let id) = key, let client = customers.first(where: { $0.id == id }), !client.name.isEmpty {
            let peers = customers.filter { normalized($0.name) == normalized(client.name) }
            guard peers.count > 1 else { return client.name }
            return disambiguated(client.name, id: id, detail: [client.businessId, client.address].filter { !$0.isEmpty }.joined(separator: " · "))
        }
        let knownName = sample.customerName.trimmingCharacters(in: .whitespacesAndNewlines)
        if case .manual = key {
            let name = knownName.isEmpty ? sample.manuallyEnteredCustomer.trimmingCharacters(in: .whitespacesAndNewlines) : knownName
            if !name.isEmpty {
                // Distinguish a free-text client from a registered one with the same label.
                return customers.contains { normalized($0.name) == normalized(name) }
                    ? name + " · " + CloudGroupWords.text(.noClient, language) : name
            }
        }
        if key != .unassigned && !knownName.isEmpty { return knownName }
        return CloudGroupWords.text(.noClient, language)
    }
    func siteLabel(_ key: CloudReportGroupKey.Site, sample: Fields, language: String) -> String {
        if case .registered(let id) = key, let site = sites.first(where: { $0.id == id }) {
            let title = [site.name, site.address].filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.joined(separator: " · ")
            let peers = sites.filter {
                $0.customerId == site.customerId && normalized($0.name) == normalized(site.name) &&
                normalized($0.address) == normalized(site.address)
            }
            if title.isEmpty { return disambiguated(CloudGroupWords.text(.noSite, language), id: id) }
            return peers.count > 1 ? disambiguated(title, id: id) : title
        }
        guard key != .unassigned else { return CloudGroupWords.text(.noSite, language) }
        let title = [sample.siteName, sample.siteAddress].filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }.joined(separator: " · ")
        if case .registered(let id) = key { return disambiguated(title.isEmpty ? CloudGroupWords.text(.noSite, language) : title, id: id) }
        return title.isEmpty ? CloudGroupWords.text(.noSite, language) : title
    }
    private func disambiguated(_ title: String, id: String, detail: String = "") -> String {
        [title, detail, "#" + String(id.prefix(8))].filter { !$0.isEmpty }.joined(separator: " · ")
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
