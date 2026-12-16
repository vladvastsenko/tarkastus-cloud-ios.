import Foundation

enum CloudScopedArchive {
    static func select(from source: LocalArchive, scope: CloudBackupScope) throws -> LocalArchive {
        guard scope != .all else { return source }
        let grouping = CloudReportGrouping(source)
        var subset = LocalArchive()
        subset.general = source.general.filter { $0.templateName.isEmpty && scope.contains(grouping.key(.init($0))) }
        subset.waterproofing = source.waterproofing.filter { $0.templateName.isEmpty && scope.contains(grouping.key(.init($0))) }
        guard !subset.general.isEmpty || !subset.waterproofing.isEmpty else { throw CocoaError(.fileReadNoSuchFile) }
        let fields = subset.general.map(CloudReportGrouping.Fields.init) + subset.waterproofing.map(CloudReportGrouping.Fields.init)
        var clients = Set(fields.map(\.customerID).filter { !$0.isEmpty })
        var sites = Set(fields.map(\.siteID).filter { !$0.isEmpty })
        for item in fields {
            let key = grouping.key(item)
            if case .registered(let id) = key.client { clients.insert(id) }
            if case .registered(let id) = key.site { sites.insert(id) }
        }
        subset.sites = source.sites.filter { sites.contains($0.id) }
        // Do not export another client's contact details if a stale report points at its site.
        guard subset.sites.allSatisfy({ clients.contains($0.customerId) }) else {
            throw NSError(domain: "PrivateBackup", code: 10, userInfo: [
                NSLocalizedDescriptionKey: "This group has a link to another client. Save a full backup instead."
            ])
        }
        subset.customers = source.customers.filter { clients.contains($0.id) }
        // Keep only report-local settings or materialize the fallback used by the source editor.
        // Never export unrelated inspector profiles, settings or templates in a group.
        for i in subset.general.indices where !subset.general[i].settingsSnapshotCreated && subset.general[i].includesSharedSettings {
            let settings = source.settings
            if subset.general[i].pdfLayout == nil { subset.general[i].pdfLayout = settings.pdfLayout }
            if subset.general[i].logoPath.isEmpty { subset.general[i].logoPath = settings.logoPath }
            if subset.general[i].signatureImagePath.isEmpty { subset.general[i].signatureImagePath = settings.signatureImagePath }
            if subset.general[i].signatureStrokes.isEmpty { subset.general[i].signatureStrokes = settings.signatureStrokes }
            if subset.general[i].headerText.isEmpty { subset.general[i].headerText = settings.headerText }
            if subset.general[i].footerText.isEmpty { subset.general[i].footerText = settings.footerText }
            if subset.general[i].inspectorName.isEmpty { subset.general[i].inspectorName = settings.inspectorName }
            if subset.general[i].inspectorCertificateNumber.isEmpty { subset.general[i].inspectorCertificateNumber = settings.inspectorCertificateNumber }
            if subset.general[i].inspectorPhone.isEmpty { subset.general[i].inspectorPhone = settings.inspectorPhone }
            if subset.general[i].inspectorEmail.isEmpty { subset.general[i].inspectorEmail = settings.inspectorEmail }
            subset.general[i].settingsSnapshotCreated = true
        }
        return subset
    }

    /// Keep target settings and ordering. Same-ID same-content is an idempotent retry.
    /// No implicit overwrite even when a different draft arrived from the same source.
    static func merged(_ incoming: LocalArchive, into existing: LocalArchive) throws -> LocalArchive {
        guard incoming.settings == AppSettings(),
              !incoming.general.isEmpty || !incoming.waterproofing.isEmpty,
              incoming.general.allSatisfy({ $0.templateName.isEmpty }),
              incoming.waterproofing.allSatisfy({ $0.templateName.isEmpty }) else { throw CocoaError(.fileReadCorruptFile) }
        let incomingIDs = incoming.general.map(\.id) + incoming.waterproofing.map(\.id)
        guard Set(incomingIDs).count == incomingIDs.count,
              Set(incoming.general.map(\.id)).isDisjoint(with: existing.waterproofing.map(\.id)),
              Set(incoming.waterproofing.map(\.id)).isDisjoint(with: existing.general.map(\.id))
        else { throw CocoaError(.fileWriteFileExists) }
        var result = existing
        result.general = try append(incoming.general, to: existing.general, id: \.id)
        result.waterproofing = try append(incoming.waterproofing, to: existing.waterproofing, id: \.id)
        result.customers = try append(incoming.customers, to: existing.customers, id: \.id)
        result.sites = try append(incoming.sites, to: existing.sites, id: \.id)
        return result
    }
    private static func append<T: Equatable>(_ additions: [T], to existing: [T], id: KeyPath<T, String>) throws -> [T] {
        let ids = additions.map { $0[keyPath: id] }
        guard !ids.contains(where: \.isEmpty), Set(ids).count == ids.count else { throw CocoaError(.fileReadCorruptFile) }
        var result = existing
        var byID: [String: T] = [:]
        for row in existing { byID[row[keyPath: id]] = row }
        for item in additions {
            if let previous = byID[item[keyPath: id]] {
                guard previous == item else { throw CocoaError(.fileWriteFileExists) }
            } else { result.append(item) }
        }
        return result
    }
}
