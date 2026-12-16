import SwiftUI
import PhotosUI
import UIKit
import ImageIO

enum PhotoFiles {
    static var directory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("TarkastusCloud/photos", isDirectory: true)
    }
    static func save(_ data: Data) throws -> String {
        // Decode large imports at a bounded size rather than allocating the full camera raster.
        guard !data.isEmpty, data.count <= 100 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 4096
              ] as CFDictionary),
              let jpeg = UIImage(cgImage: image).jpegData(compressionQuality: 0.85) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let name = UUID().uuidString.lowercased() + ".jpg"
        try jpeg.write(to: directory.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return name
    }
    static func saveSignature(_ data: Data) throws -> String {
        try savePNG(SignatureRaster.normalizedPNG(data))
    }
    static func savePNG(_ data: Data, prefix: String = "") throws -> String {
        guard UIImage(data: data) != nil, prefix.isEmpty || prefix == "marked_" || prefix == "plan_" else { throw CocoaError(.fileReadCorruptFile) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let name = prefix + UUID().uuidString.lowercased() + ".png"
        try data.write(to: directory.appendingPathComponent(name), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        return name
    }
    static func image(_ path: String) -> UIImage? {
        guard CloudPDFExchangePolicy.validName(path), path == URL(fileURLWithPath: path).lastPathComponent else { return nil }
        let url = directory.appendingPathComponent(path)
        guard let info = try? url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey]),
              info.isRegularFile == true, info.isSymbolicLink != true else { return nil }
        return UIImage(contentsOfFile: url.path)
    }
}

struct PhotoAttachmentView: View {
    @Binding var paths: [String]
    var showThumbnails = true
    @State private var selection: [PhotosPickerItem] = []
    @State private var error: String?
    @State private var camera = false
    @State private var removing: String?
    @State private var confirmRemoval = false
    @State private var importing = false
    var body: some View {
        Group {
        HStack {
            Button { camera = true } label: { Label("Ota kuva", systemImage: "camera") }
                .buttonStyle(.borderless)
                .disabled(importing || !UIImagePickerController.isSourceTypeAvailable(.camera))
            Spacer()
            PhotosPicker(selection: $selection, maxSelectionCount: 20, matching: .images) {
                Label("Valitse kuva", systemImage: "photo")
            }.buttonStyle(.borderless).disabled(importing)
        }
        .sheet(isPresented: $camera) {
            CameraCapture { image in
                camera = false
                guard let image else { return }
                guard let data = image.jpegData(compressionQuality: 0.95) else { self.error = AppMessage.text("Could not load or save photo."); return }
                do { paths.append(try PhotoFiles.save(data)) }
                catch { self.error = AppMessage.text("Could not load or save photo.") }
            }.ignoresSafeArea()
        }
        if showThumbnails {
        ForEach(paths, id: \.self) { path in
            HStack {
                if let image = PhotoFiles.image(path) {
                    Image(uiImage: image).resizable().scaledToFit().frame(height: 90)
                }
                Spacer()
                Button(role: .destructive) { removing = path; confirmRemoval = true } label: { Image(systemName: "trash") }.buttonStyle(.borderless).accessibilityLabel(Text("Remove photo"))
            }
        }
        }
        if let error { Text(error).foregroundColor(.red) }
        }
        .confirmationDialog("Remove photo?", isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button("Remove photo", role: .destructive) { if let removing { paths.removeAll { $0 == removing } }; removing = nil }
            Button("Cancel", role: .cancel) { removing = nil }
        }
        .task(id: selection) {
            let items = selection
            guard !items.isEmpty, !importing else { return }
            importing = true
            defer { selection = []; importing = false }
                for item in items {
                    do {
                        if let data = try await item.loadTransferable(type: Data.self) {
                            try Task.checkCancellation()
                            paths.append(try PhotoFiles.save(data))
                        }
                        else { self.error = AppMessage.text("Could not load or save photo.") }
                    } catch { if Task.isCancelled { return }; self.error = AppMessage.text("Could not load or save photo.") }
                }
        }
    }
}

struct CameraCapture: UIViewControllerRepresentable {
    var completion: (UIImage?) -> Void
    func makeCoordinator() -> Coordinator { Coordinator(completion: completion) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let completion: (UIImage?) -> Void
        init(completion: @escaping (UIImage?) -> Void) { self.completion = completion }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { completion(nil) }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            completion(info[.originalImage] as? UIImage)
        }
    }
}
