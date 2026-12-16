import SwiftUI

struct CloudGroupedReports<T, Row: View>: View {
    let values: [T]
    let itemID: KeyPath<T, String>
    let grouping: CloudReportGrouping
    let grouped: Bool
    let language: String
    let fields: (T) -> CloudReportGrouping.Fields
    @ViewBuilder let row: (T) -> Row
    var body: some View {
        if grouped {
            ForEach(grouping.groups(values, fields: fields)) { group in
                Section {
                    ForEach(group.rows, id: itemID) { value in row(value) }
                } header: {
                    Text(grouping.clientLabel(group.key.client, sample: group.sample, language: language)
                         + " → " + grouping.siteLabel(group.key.site, sample: group.sample, language: language))
                }
            }
        } else {
            ForEach(values, id: itemID) { value in row(value) }
        }
    }
}

struct CloudReportGroupingPicker: View {
    @Binding var grouped: Bool
    let language: String
    var body: some View {
        Picker(CloudGroupWords.text(.grouped, language), selection: $grouped) {
            Text(CloudGroupWords.text(.all, language)).tag(false)
            Text(CloudGroupWords.text(.grouped, language)).tag(true)
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("report-group-mode")
    }
}

struct CloudBackupScopePicker: View {
    let archive: LocalArchive
    @Binding var selection: CloudBackupScope
    let language: String
    private var groups: [CloudReportGrouping.Group<CloudReportGrouping.Fields>] {
        let reports = archive.general.filter { $0.templateName.isEmpty }.map(CloudReportGrouping.Fields.init)
        let legacy = archive.waterproofing.filter { $0.templateName.isEmpty }.map(CloudReportGrouping.Fields.init)
        return CloudReportGrouping(archive).groups(reports + legacy, fields: { $0 })
    }
    private var options: [(CloudBackupScope, String)] {
        let grouping = CloudReportGrouping(archive)
        var clients = Set<CloudReportGroupKey.Client>()
        var result: [(CloudBackupScope, String)] = []
        for group in groups {
            let client = grouping.clientLabel(group.key.client, sample: group.sample, language: language)
            if clients.insert(group.key.client).inserted { result.append((.client(group.key.client), client)) }
            let site = grouping.siteLabel(group.key.site, sample: group.sample, language: language)
            result.append((.site(group.key), client + " → " + site))
        }
        return result
    }
    var body: some View {
        Picker(CloudGroupWords.text(.scope, language), selection: $selection) {
            Text(CloudGroupWords.text(.all, language)).tag(CloudBackupScope.all)
            ForEach(options.indices, id: \.self) { i in
                Text(options[i].1).tag(options[i].0)
            }
        }.accessibilityIdentifier("backup-scope")
    }
}
