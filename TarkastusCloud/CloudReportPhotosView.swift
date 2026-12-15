import SwiftUI

struct CloudReportPhotosView: View {
    @Binding var photos: [GeneralReportPhoto]
    let language: String
    @State private var editing: GeneralReportPhoto?
    var body: some View {
        PhotoAttachmentView(paths: Binding(
            get: { photos.map(\.filePath) },
            set: { paths in
                photos = paths.map { path in photos.first(where: { $0.filePath == path }) ?? GeneralReportPhoto(filePath: path) }
            }
        ), showThumbnails: false)
        ForEach($photos, id: \.id) { $photo in
            VStack(alignment: .leading) {
                if !photo.annotatedPath.isEmpty, let image = PhotoFiles.image(photo.annotatedPath) {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 180)
                } else if let image = PhotoFiles.image(photo.filePath) {
                    Image(uiImage: image).resizable().scaledToFit().frame(maxHeight: 120)
                }
                Picker(CloudMediaWords.category(language), selection: Binding(
                    get: { ["before","after"].contains(photo.category ?? "") ? (photo.category ?? "") : "" },
                    set: { photo.category = $0 }
                )) {
                    ForEach(["","before","after"],id:\.self) { category in
                        Text(CloudMediaWords.categoryTitle(category,language)).tag(category)
                    }
                }
                TextField(CloudMediaWords.caption(language),text:$photo.caption,axis:.vertical)
                HStack {
                    Button(CloudMediaWords.edit(language)) { editing = photo }
                    Spacer()
                    if !photo.annotatedPath.isEmpty {
                        Button(CloudMediaWords.original(language)) { photo.annotatedPath = "" }
                    }
                    Button(role: .destructive) {
                        let id = photo.id
                        photos.removeAll { $0.id == id }
                    } label: { Image(systemName: "trash") }.accessibilityLabel(Text("Remove photo"))
                }.buttonStyle(.borderless)
            }
        }
        .sheet(item: Binding(
            get: { editing.map { CloudPhotoEditItem(photo: $0) } },
            set: { editing = $0?.photo }
        )) { item in
            CloudImageMarkupView(sourcePath:item.photo.annotatedPath.isEmpty ? item.photo.filePath : item.photo.annotatedPath, language:language) { path in
                if let i = photos.firstIndex(where: { $0.id == item.photo.id }) { photos[i].annotatedPath = path }
            }
        }
    }
}
private struct CloudPhotoEditItem: Identifiable {
    let photo: GeneralReportPhoto
    var id: String { photo.id }
}
