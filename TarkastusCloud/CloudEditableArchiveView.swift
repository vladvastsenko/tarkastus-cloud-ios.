import SwiftUI

struct CloudEditableArchiveView: View {
    @EnvironmentObject private var store: LocalReportStore
    @EnvironmentObject private var premium: CloudPremium
    @EnvironmentObject private var network: CloudNetwork
    let appLanguage: String
    @State private var archiveQuery = ""
    @State private var archiveGrouped = false
    @State private var selectedForCollection = Set<String>()
    @State private var removingReport: GeneralInspectionReport?
    @State private var confirmReportRemoval = false
    var body: some View {
        List {
                    NavigationLink("PDF") { PDFArchiveView() }
                        .accessibilityIdentifier("archive-local-pdfs")
                    Section("Mallit") {
                        CloudTemplateTransferView(language: appLanguage)
                        ForEach(store.archive.general.filter { !$0.templateName.isEmpty && matches($0) }, id: \.id) { template in
                            NavigationLink(template.templateName) {
                                GeneralDraftView(report: newDraft(template))
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { removingReport = template; confirmReportRemoval = true } label: {
                                    Label(UniversalEditorLabel.remove.text(appLanguage), systemImage: "trash")
                                }
                            }
                        }
                    }
                    NavigationLink { CloudCollectionView(language: appLanguage, selected: $selectedForCollection) } label: {
                        Label(CloudCollectionWords.title(appLanguage), systemImage: "doc.on.doc")
                    }
                    CloudReportGroupingPicker(grouped: $archiveGrouped, language: appLanguage)
                    CloudGroupedReports(values: store.archive.general.filter { $0.templateName.isEmpty && matches($0) },
                                        itemID: \.id, grouping: CloudReportGrouping(store.archive),
                                        grouped: archiveGrouped, language: appLanguage, fields: CloudReportGrouping.Fields.init) { report in
                            NavigationLink {
                                GeneralDraftView(report: report)
                            } label: {
                                VStack(alignment: .leading) {
                                    Text(report.title(language: appLanguage))
                                    Text(report.siteAddress.isEmpty ? report.createdAt : report.siteAddress).font(.caption)
                                }
                            }
                            .accessibilityLabel(Text(report.title(language: appLanguage)))
                            .accessibilityValue(Text(report.siteAddress.isEmpty ? report.createdAt : report.siteAddress))
                            .accessibilityIdentifier("archive-report-" + report.id)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) { removingReport = report; confirmReportRemoval = true } label: {
                                    Label(UniversalEditorLabel.remove.text(appLanguage), systemImage: "trash")
                                }
                            }
                    }
                            }.navigationTitle("Archive")
                                .searchable(text: $archiveQuery, prompt: Text(CloudReportSearch.title(appLanguage)))
                                .confirmationDialog(UniversalEditorLabel.remove.text(appLanguage) + "?", isPresented: $confirmReportRemoval, titleVisibility: .visible) {
                                    Button(UniversalEditorLabel.remove.text(appLanguage), role: .destructive) {
                                        if let report = removingReport, premium.hasPremium || network.status == .online {
                                            var next = store.archive
                                            next.general.removeAll { $0.id == report.id }
                                            _ = store.commit(next)
                                        }
                                        removingReport = nil
                                    }
                                    Button("Cancel", role: .cancel) { removingReport = nil }
                                } message: { Text(removingReport?.templateName.isEmpty == false ? removingReport?.templateName ?? "" : removingReport?.title(language: appLanguage) ?? "") }
                                .onAppear { store.refreshArchiveView() }
                                .onDisappear { archiveQuery = "" }
    }
    private func matches(_ report: GeneralInspectionReport) -> Bool {
        CloudReportSearch.matches(archiveQuery, fields: [
            report.customerName, report.siteName, report.siteAddress, report.customerAddress,
            report.documentTitle ?? "", report.templateName, report.inspectorName,
            report.clientOrRepresentative, report.folderPath, report.title(language: appLanguage),
            report.kind.title(language: appLanguage)
        ] + CloudReportSearch.dateFields(report.createdAt) + CloudReportSearch.dateFields(report.inspectionDate))
    }
}
