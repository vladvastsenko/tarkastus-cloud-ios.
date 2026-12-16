import SwiftUI
import UIKit

private enum CloudMarkTool: String, CaseIterable {
    case pen, arrow, rectangle, ellipse
    var symbol: String {
        switch self {
        case .pen: return "pencil.tip"
        case .arrow: return "arrow.up.right"
        case .rectangle: return "rectangle"
        case .ellipse: return "circle"
        }
    }
}
private struct CloudMark {
    var tool: CloudMarkTool
    var points: [CGPoint]
    var color: UIColor
    func path(in size: CGSize) -> Path {
        var p = Path()
        guard let first = points.first, let last = points.last else { return p }
        func map(_ pt: CGPoint) -> CGPoint { CGPoint(x: pt.x * size.width, y: pt.y * size.height) }
        let a = map(first), b = map(last)
        switch tool {
        case .pen:
            p.move(to: a)
            for pt in points.dropFirst() { p.addLine(to: map(pt)) }
        case .rectangle, .ellipse:
            let rect = CGRect(x: min(a.x,b.x), y: min(a.y,b.y), width: abs(b.x-a.x), height: abs(b.y-a.y))
            if tool == .rectangle { p.addRect(rect) } else { p.addEllipse(in: rect) }
        case .arrow:
            p.move(to: a); p.addLine(to: b)
            let angle = atan2(b.y-a.y,b.x-a.x)
            let length = min(min(size.width,size.height) * 0.045, hypot(b.x-a.x,b.y-a.y) * 0.45)
            for delta in [-CGFloat.pi/6, CGFloat.pi/6] {
                p.move(to: b)
                p.addLine(to: CGPoint(x: b.x-length*cos(angle+delta), y: b.y-length*sin(angle+delta)))
            }
        }
        return p
    }
}
struct CloudImageMarkupView: View {
    let sourcePath: String
    let language: String
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var tool: CloudMarkTool = .pen
    @State private var colorIndex = 0
    @State private var marks: [CloudMark] = []
    @State private var active: [CGPoint] = []
    @State private var error = ""
    private let colors: [UIColor] = [.systemRed, .systemBlue, .systemGreen, .systemYellow, .black, .white]
    var body: some View {
        NavigationStack {
            VStack {
                if let image = PhotoFiles.image(sourcePath) {
                    GeometryReader { geo in
                        let scale = min(geo.size.width / image.size.width, geo.size.height / image.size.height)
                        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                        ZStack {
                            Image(uiImage: image).resizable().frame(width: size.width, height: size.height)
                            Canvas { context, canvasSize in
                                let current = CloudMark(tool: tool, points: active, color: colors[colorIndex])
                                for mark in marks + [current] {
                                    context.stroke(mark.path(in: canvasSize), with: .color(Color(uiColor: mark.color)),
                                        style: StrokeStyle(lineWidth: max(2, min(canvasSize.width, canvasSize.height) * 0.007), lineCap: .round, lineJoin: .round))
                                }
                            }.frame(width: size.width, height: size.height)
                            .contentShape(Rectangle())
                            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                                guard size.width > 0, size.height > 0 else { return }
                                let point = CGPoint(x: min(1,max(0,v.location.x/size.width)), y: min(1,max(0,v.location.y/size.height)))
                                if tool == .pen || active.isEmpty { active.append(point) }
                                else { active = [active[0],point] }
                            }.onEnded { _ in
                                if active.count > 1 { marks.append(CloudMark(tool: tool, points: active, color: colors[colorIndex])) }
                                active = []
                            })
                        }.frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    HStack {
                        ForEach(CloudMarkTool.allCases, id: \.self) { item in
                            Button { tool = item; active = [] } label: {
                                Image(systemName: item.symbol).padding(8)
                                    .background(tool == item ? Color.accentColor.opacity(0.2) : Color.clear)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                            }.accessibilityLabel(Text(item.rawValue))
                        }
                        Button { if !marks.isEmpty { marks.removeLast() } } label: { Image(systemName: "arrow.uturn.backward") }
                            .disabled(marks.isEmpty).accessibilityLabel(Text(CloudMediaWords.undo(language)))
                    }
                    HStack {
                        ForEach(colors.indices, id: \.self) { i in
                            Button { colorIndex = i } label: {
                                Circle().fill(Color(uiColor: colors[i])).frame(width: 25, height: 25)
                                    .overlay(Circle().strokeBorder(colorIndex == i ? Color.accentColor : Color.gray, lineWidth: colorIndex == i ? 3 : 1))
                            }
                        }
                    }.padding(.bottom)
                    if !error.isEmpty { Text(error).foregroundColor(.red) }
                    Button("Tallenna") { save(image) }.buttonStyle(.borderedProminent).disabled(marks.isEmpty)
                } else { Text("Missing photo") }
            }.padding()
            .navigationTitle(CloudMediaWords.edit(language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
    private func save(_ image: UIImage) {
        let scale = min(1, 3200 / max(image.size.width,image.size.height))
        let size = CGSize(width: image.size.width*scale,height: image.size.height*scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let result = UIGraphicsImageRenderer(size: size, format: format).image { context in
            image.draw(in: CGRect(origin: .zero,size: size))
            let cg = context.cgContext
            cg.setLineWidth(max(2,min(size.width,size.height)*0.007))
            cg.setLineCap(.round); cg.setLineJoin(.round)
            for mark in marks {
                cg.setStrokeColor(mark.color.cgColor)
                cg.addPath(mark.path(in: size).cgPath)
                cg.strokePath()
            }
        }
        do {
            guard let data = result.pngData() else { throw CocoaError(.fileWriteUnknown) }
            let path = try PhotoFiles.savePNG(data, prefix: "marked_")
            onSave(path); dismiss()
        } catch { self.error = AppMessage.error(error, fallback: "Local file operation failed.") }
    }
}
