import SwiftUI
import PDFKit
import UniformTypeIdentifiers

private struct CloudPlanImport: Identifiable {
    let id = UUID()
    let url: URL
    let title: String
}
struct CloudPlanEditor: View {
    @Binding var pages: [CloudPlanPage]
    let pins: [CloudNumberedPin]
    let language: String
    let onDelete: (String) -> Void
    @State private var importing = false
    @State private var pending: CloudPlanImport?
    @State private var editing: CloudPlanPage?
    @State private var removing: String?
    @State private var confirmRemoval = false
    @State private var error = ""
    var body: some View {
        Section(CloudMediaWords.plans(language)) {
            Button(CloudMediaWords.importPlan(language)) { importing = true }
            ForEach($pages) { $page in
                VStack(alignment: .leading) {
                    Text(page.title + " · " + CloudMediaWords.page(language) + " " + String(page.page + 1)).font(.headline)
                    CloudPlanCanvas(page: page, pins: pins, onTap: nil).frame(height: 180)
                    TextField(CloudMediaWords.comment(language), text: $page.comment, axis: .vertical)
                    HStack {
                        Button(CloudMediaWords.edit(language)) { editing = page }
                        Spacer()
                        if page.annotatedPath != nil {
                            Button(CloudMediaWords.original(language)) { page.annotatedPath = nil }
                        }
                    }.buttonStyle(.borderless)
                    Button(UniversalEditorLabel.remove.text(language), role: .destructive) {
                        removing = page.id
                        confirmRemoval = true
                    }.buttonStyle(.borderless)
                }
            }
            if !error.isEmpty { Text(error).foregroundColor(.red) }
        }
        .confirmationDialog(UniversalEditorLabel.remove.text(language) + "?", isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button(UniversalEditorLabel.remove.text(language), role: .destructive) {
                if let id = removing { pages.removeAll { $0.id == id }; onDelete(id) }
                removing = nil
            }
            Button("Cancel", role: .cancel) { removing = nil }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf]) { result in
            do {
                let url = try result.get()
                let accessed = url.startAccessingSecurityScopedResource()
                defer { if accessed { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size > 0, size <= 100 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
                let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString,isDirectory:true)
                try FileManager.default.createDirectory(at: directory,withIntermediateDirectories:true)
                let copy = directory.appendingPathComponent("plan.pdf")
                do {
                    try FileManager.default.copyItem(at: url,to: copy)
                    guard let pdf = PDFDocument(url: copy), !pdf.isLocked, pdf.pageCount > 0 else { throw CocoaError(.fileReadCorruptFile) }
                    pending = CloudPlanImport(url: copy,title: url.deletingPathExtension().lastPathComponent)
                } catch {
                    try? FileManager.default.removeItem(at: directory)
                    throw error
                }
            } catch { self.error = AppMessage.error(error, fallback: "Local file operation failed.") }
        }
        .sheet(item: $pending) { item in
            CloudPlanPagePicker(item: item, language: language) { newPages in pages.append(contentsOf:newPages) }
        }
        .sheet(item: $editing) { page in
            CloudImageMarkupView(sourcePath: page.displayPath, language: language) { path in
                if let i = pages.firstIndex(where: { $0.id == page.id }) { pages[i].annotatedPath = path }
            }
        }
    }
}

private struct CloudPlanPagePicker: View {
    let item: CloudPlanImport
    let language: String
    let onAdd: ([CloudPlanPage]) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var selected = Set<Int>()
    @State private var error = ""
    var body: some View {
        NavigationStack {
            List {
                if let pdf = PDFDocument(url: item.url) {
                    ForEach(0..<pdf.pageCount,id:\.self) { i in
                        Button {
                            if selected.contains(i) { selected.remove(i) } else { selected.insert(i) }
                        } label: {
                            HStack {
                                Text(CloudMediaWords.page(language) + " " + String(i+1))
                                Spacer()
                                if selected.contains(i) { Image(systemName:"checkmark.circle.fill") }
                            }
                        }
                    }
                    Button(CloudMediaWords.addPages(language)) { add(pdf) }.disabled(selected.isEmpty)
                }
                if !error.isEmpty { Text(error).foregroundColor(.red) }
            }
            .navigationTitle(item.title)
            .toolbar { ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } } }
        }.onDisappear { try? FileManager.default.removeItem(at:item.url.deletingLastPathComponent()) }
    }
    private func add(_ pdf: PDFDocument) {
        var output: [CloudPlanPage] = []
        do {
            for i in selected.sorted() {
                let entry = try autoreleasepool { () throws -> CloudPlanPage in
                    guard let page = pdf.page(at:i) else { throw CocoaError(.fileReadCorruptFile) }
                    let bounds = page.bounds(for:.mediaBox)
                    guard bounds.width.isFinite, bounds.height.isFinite, bounds.width > 0, bounds.height > 0 else { throw CocoaError(.fileReadCorruptFile) }
                    let rotated = abs(page.rotation % 180) == 90
                    let width = rotated ? bounds.height : bounds.width
                    let height = rotated ? bounds.width : bounds.height
                    let scale = 3000 / max(width,height)
                    let image = page.thumbnail(of:CGSize(width:width*scale,height:height*scale),for:.mediaBox)
                    guard let data = image.pngData() else { throw CocoaError(.fileWriteUnknown) }
                    let path = try PhotoFiles.savePNG(data,prefix:"plan_")
                    return CloudPlanPage(title:item.title,page:i,imagePath:path)
                }
                output.append(entry)
            }
            onAdd(output); dismiss()
        } catch {
            for entry in output { try? FileManager.default.removeItem(at: PhotoFiles.directory.appendingPathComponent(entry.imagePath)) }
            self.error = AppMessage.error(error,fallback:"Local file operation failed.")
        }
    }
}
struct CloudPlanCanvas: View {
    let page: CloudPlanPage
    let pins: [CloudNumberedPin]
    let onTap: ((CGPoint) -> Void)?
    @State private var zoom: CGFloat = 1
    var body: some View {
        VStack(spacing: 8) {
            if onTap != nil {
                HStack {
                    Button { zoom = max(1, zoom - 0.5) } label: { Image(systemName: "minus.magnifyingglass") }
                        .disabled(zoom <= 1)
                    Slider(value: $zoom, in: 1...4, step: 0.25)
                    Button { zoom = min(4, zoom + 0.5) } label: { Image(systemName: "plus.magnifyingglass") }
                        .disabled(zoom >= 4)
                }
                .buttonStyle(.borderless)
            }
            GeometryReader { geo in
                if let image = PhotoFiles.image(page.displayPath) ?? PhotoFiles.image(page.imagePath),
                   image.size.width > 0, image.size.height > 0 {
                    let scale = min(geo.size.width/image.size.width, geo.size.height/image.size.height)
                    let size = CGSize(width:image.size.width*scale*zoom, height:image.size.height*scale*zoom)
                    if onTap != nil {
                        ScrollView([.horizontal, .vertical]) {
                            canvas(image, size: size)
                                .frame(minWidth: geo.size.width, minHeight: geo.size.height)
                        }
                    } else {
                        canvas(image, size: size).frame(maxWidth:.infinity,maxHeight:.infinity)
                    }
                } else { Text("Missing photo") }
            }
        }
        .onChange(of: page.id) { _ in zoom = 1 }
    }
    private func canvas(_ image: UIImage, size: CGSize) -> some View {
        ZStack(alignment:.topLeading) {
            Image(uiImage:image).resizable().frame(width:size.width,height:size.height)
            ForEach(pins.filter { $0.pin.pageID == page.id && $0.pin.valid }) { item in
                Text(item.label).font(.caption.bold()).foregroundColor(.white)
                    .padding(5).background(Circle().fill(Color.red))
                    .position(x: CGFloat(item.pin.x)*size.width,y:CGFloat(item.pin.y)*size.height)
                    .allowsHitTesting(false)
            }
        }
        .frame(width:size.width,height:size.height)
        .contentShape(Rectangle())
        .gesture(SpatialTapGesture().onEnded { v in
            guard size.width > 0, size.height > 0, let onTap,
                  CGRect(origin: .zero, size: size).contains(v.location) else { return }
            onTap(CGPoint(x:v.location.x/size.width,y:v.location.y/size.height))
        }, including: onTap == nil ? .none : .all)
    }
}

struct CloudPlanPinEditor: View {
    let pages: [CloudPlanPage]
    let pins: [CloudNumberedPin]
    let number: Int
    var photoNumber: Int? = nil
    let language: String
    @Binding var pin: CloudPlanPin?
    @State private var open = false
    @State private var selected = ""
    var body: some View {
        if !pages.isEmpty {
            Button(CloudMediaWords.pin(language) + (pin == nil ? "" : " · #" + String(number) + (photoNumber.map { "." + String($0) } ?? ""))) {
                selected = pin?.pageID ?? pages.first?.id ?? ""
                open = true
            }
            .sheet(isPresented: $open) {
                NavigationStack {
                    VStack {
                        Picker(CloudMediaWords.plans(language),selection:$selected) {
                            ForEach(pages) { page in Text(page.title + " · " + String(page.page+1)).tag(page.id) }
                        }
                        Text(CloudMediaWords.tap(language)).font(.caption)
                        if let page = pages.first(where: { $0.id == selected }) {
                            CloudPlanCanvas(page:page,pins:pins) { pt in
                                pin = CloudPlanPin(pageID:page.id,x:Double(pt.x),y:Double(pt.y))
                                open = false
                            }
                        }
                    }.padding().navigationTitle(CloudMediaWords.pin(language))
                    .toolbar { ToolbarItem(placement:.cancellationAction) { Button("Cancel") { open = false } } }
                }
            }
            if pin != nil {
                Button(UniversalEditorLabel.remove.text(language) + " · " + CloudMediaWords.pin(language),role:.destructive) { pin = nil }
            }
        }
    }
}
