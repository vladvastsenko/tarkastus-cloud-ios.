import SwiftUI
import UIKit

struct CloudCustomSectionsEditor: View {
    @Binding var sections: [CloudCustomSection]
    let language: String
    @State private var designing = true
    var body: some View {
        Toggle(CloudCustomWords.design(language), isOn: $designing)
        ForEach($sections) { $section in
            Section {
                if designing {
                    TextField(CloudCustomWords.section(language), text: $section.title)
                }
                ForEach($section.fields) { $field in
                    VStack(alignment: .leading, spacing: 8) {
                        if designing {
                            TextField(UniversalEditorLabel.fieldName.text(language), text: $field.label)
                            Picker(UniversalEditorLabel.fieldName.text(language), selection: $field.kind) {
                                ForEach(CloudFieldKind.allCases) { kind in
                                    Text(kind.title(language)).tag(kind)
                                }
                            }.onChange(of: field.kind) { _ in
                                field.clearValue()
                                field.optionText = ""
                            }
                            if field.kind == .photos {
                                Picker(CloudPDFWords.columns(language), selection: Binding(
                                    get: { field.gridColumns }, set: { field.photoColumns = $0 }
                                )) { ForEach(1...4, id: \.self) { Text(String($0)).tag($0) } }
                                Picker(CloudPDFWords.rows(language), selection: Binding(
                                    get: { field.gridRows }, set: { field.photoRows = $0 }
                                )) { ForEach(1...6, id: \.self) { Text(String($0)).tag($0) } }
                                Toggle(CloudPDFWords.separate(language), isOn: Binding(
                                    get: { field.separatePhotoPages ?? false }, set: { field.separatePhotoPages = $0 }
                                ))
                            }
                            if field.kind != .heading {
                                Toggle(CloudCustomWords.required(language), isOn: $field.required)
                            }
                            if [.single, .multiple, .table].contains(field.kind) {
                                TextField(CloudCustomWords.options(language), text: $field.optionText, axis: .vertical)
                                    .onChange(of: field.optionText) { _ in
                                        if field.kind == .table {
                                            let count = field.columns.count
                                            field.rows = field.rows.map { row in
                                                Array((row + Array(repeating: "", count: count)).prefix(count))
                                            }
                                        }
                                    }
                            }
                        } else {
                            Text(field.label + (field.required && field.kind != .heading ? " *" : "")).font(.headline)
                        }
                        CloudCustomValueEditor(field: $field, language: language)
                        if designing {
                            HStack {
                                Button { moveField(field.id, section: section.id, offset: -1) } label: { Image(systemName: "arrow.up") }
                                Button { moveField(field.id, section: section.id, offset: 1) } label: { Image(systemName: "arrow.down") }
                                Spacer()
                                Button(role: .destructive) {
                                    let id = field.id
                                    section.fields.removeAll { $0.id == id }
                                } label: { Text(UniversalEditorLabel.remove.text(language)) }
                            }.buttonStyle(.borderless)
                        }
                    }
                }
                if designing {
                    Button(UniversalEditorLabel.addField.text(language)) { section.fields.append(CloudCustomField()) }
                    HStack {
                        Button { moveSection(section.id, offset: -1) } label: { Image(systemName: "arrow.up") }
                        Button { moveSection(section.id, offset: 1) } label: { Image(systemName: "arrow.down") }
                        Spacer()
                        Button(role: .destructive) {
                            let id = section.id
                            sections.removeAll { $0.id == id }
                        } label: { Text(UniversalEditorLabel.remove.text(language)) }
                    }.buttonStyle(.borderless)
                }
            } header: {
                Text(section.title.isEmpty ? CloudCustomWords.section(language) : section.title)
            }
        }
        if designing {
            Button(CloudCustomWords.addSection(language)) { sections.append(CloudCustomSection(fields: [CloudCustomField()])) }
        }
    }
    private func moveSection(_ id: String, offset: Int) {
        guard let i = sections.firstIndex(where: { $0.id == id }), sections.indices.contains(i + offset) else { return }
        sections.swapAt(i, i + offset)
    }
    private func moveField(_ id: String, section: String, offset: Int) {
        guard let s = sections.firstIndex(where: { $0.id == section }),
              let i = sections[s].fields.firstIndex(where: { $0.id == id }),
              sections[s].fields.indices.contains(i + offset) else { return }
        sections[s].fields.swapAt(i, i + offset)
    }
}

private struct CloudCustomValueEditor: View {
    @Binding var field: CloudCustomField
    let language: String
    @State private var drawing = false
    @EnvironmentObject private var store: LocalReportStore
    var body: some View {
        switch field.kind {
        case .heading:
            EmptyView()
        case .shortText:
            TextField(UniversalEditorLabel.fieldValue.text(language), text: $field.value)
        case .longText:
            TextField(UniversalEditorLabel.fieldValue.text(language), text: $field.value, axis: .vertical)
        case .number:
            TextField(UniversalEditorLabel.fieldValue.text(language), text: $field.value).keyboardType(.numbersAndPunctuation)
        case .checkbox:
            Toggle(field.label.isEmpty ? field.kind.title(language) : field.label, isOn: Binding(
                get: { field.value == "true" }, set: { field.value = $0 ? "true" : "false" }
            ))
            if field.value.isEmpty { Button(CloudCustomWords.no(language)) { field.value = "false" } }
        case .single:
            Picker(UniversalEditorLabel.fieldValue.text(language), selection: $field.value) {
                Text("—").tag("")
                ForEach(field.options, id: \.self) { Text($0).tag($0) }
            }
        case .multiple:
            ForEach(field.options, id: \.self) { option in
                Toggle(option, isOn: Binding(
                    get: { field.value.components(separatedBy: .newlines).contains(option) },
                    set: { checked in
                        var selected = Set(field.value.components(separatedBy: .newlines))
                        if checked { selected.insert(option) } else { selected.remove(option) }
                        field.value = field.options.filter { selected.contains($0) }.joined(separator: "\n")
                    }
                ))
            }
        case .dateTime:
            DatePicker(field.kind.title(language), selection: Binding(
                get: { ISO8601DateFormatter().date(from: field.value) ?? Date() },
                set: { field.value = ISO8601DateFormatter().string(from: $0) }
            ))
            if field.value.isEmpty {
                Button(field.kind.title(language)) { field.value = ISO8601DateFormatter().string(from: Date()) }
            } else {
                Button(UniversalEditorLabel.remove.text(language)) { field.value = "" }
            }
        case .table:
            ForEach(field.rows.indices, id: \.self) { row in
                VStack(alignment: .leading) {
                    ForEach(field.columns.indices, id: \.self) { col in
                        TextField(field.columns[col], text: Binding(
                            get: { field.rows.indices.contains(row) && field.rows[row].indices.contains(col) ? field.rows[row][col] : "" },
                            set: { value in
                                guard field.rows.indices.contains(row) else { return }
                                while field.rows[row].count <= col { field.rows[row].append("") }
                                field.rows[row][col] = value
                            }
                        ))
                    }
                    Button(UniversalEditorLabel.remove.text(language), role: .destructive) {
                        if field.rows.indices.contains(row) { field.rows.remove(at: row) }
                    }
                }
            }
            Button(CloudCustomWords.addRow(language)) { field.rows.append(Array(repeating: "", count: field.columns.count)) }
        case .photos:
            PhotoAttachmentView(paths: $field.attachments)
        case .signature:
            if let path = field.attachments.first, let image = PhotoFiles.image(path) {
                Image(uiImage: image).resizable().scaledToFit().frame(height: 90)
                Button(UniversalEditorLabel.remove.text(language), role: .destructive) { field.attachments = [] }
            }
            Button("Draw signature") { drawing = true }
                .sheet(isPresented: $drawing) {
                    SignatureDrawingView { data in
                        do { field.attachments = [try PhotoFiles.saveSignature(data)] }
                        catch { store.errorMessage = AppMessage.error(error, fallback: "Local file operation failed.") }
                    }
                }
        }
    }
}
