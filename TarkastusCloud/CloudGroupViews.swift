import SwiftUI

enum CloudGroupWords {
    enum Key { case all, grouped, noClient, noSite, scope, add, importGroup, scopedNote, saveFiles, count, crossClient }
    static func backupError(_ error: Error, language: String) -> String {
        let ns = error as NSError
        if ns.domain == "PrivateBackup", ns.code == 10 { return text(.crossClient, language) }
        return AppMessage.error(error, fallback: "Local file operation failed.")
    }
    static func text(_ key: Key, _ language: String) -> String {
        // English fallback matches the original archive controls; Finnish and Russian are explicit.
        let words: (String, String, String)
        switch key {
        case .all: words = ("All reports", "Kaikki raportit", "Все отчёты")
        case .grouped: words = ("Client → Site", "Asiakas → Kohde", "Клиент → Объект")
        case .noClient: words = ("No linked client", "Ei linkitettyä asiakasta", "Без привязки к клиенту")
        case .noSite: words = ("No linked site", "Ei linkitettyä kohdetta", "Без привязки к объекту")
        case .scope: words = ("Backup scope", "Varmuuskopion sisältö", "Что сохранить")
        case .add: words = ("Add reports without replacing the archive", "Lisää raportit korvaamatta arkistoa", "Добавить отчёты без замены архива")
        case .importGroup: words = ("Import selected group?", "Tuodaanko valittu ryhmä?", "Импортировать выбранную группу?")
        case .scopedNote: words = ("A group backup contains editable reports and their attachments. Previously exported PDFs are included only in a full backup.", "Ryhmäkopio sisältää muokattavat raportit ja niiden liitteet. Aiemmin viedyt PDF-tiedostot sisältyvät vain täydelliseen kopioon.", "Копия группы содержит редактируемые отчёты и их вложения. Ранее сохранённые PDF входят только в полную копию.")
        case .saveFiles: words = ("Save to Files (device or Google Drive)", "Tallenna Tiedostot-appiin (laite tai Google Drive)", "Сохранить в «Файлы» (устройство или Google Drive)")
        case .crossClient: words = ("This group has a link to another client. Save a full backup instead.", "Ryhmällä on linkki toiseen asiakkaaseen. Tallenna täydellinen varmuuskopio.", "В группе есть связь с другим клиентом. Сохраните полную резервную копию.")
        case .count: words = ("Selected reports", "Valitut raportit", "Выбрано отчётов")
        }
        switch String(language.split(separator: "-").first ?? "en") {
        case "fi": return words.1
        case "ru": return words.2
        default: return words.0
        }
    }
}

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
