import UIKit
import Foundation
import ImageIO
import PDFKit

enum ReportPDF {
    // Use the same explicit document font for measurement and drawing.
    // The system font produced an incorrect Unicode mapping for Cyrillic к
    // in the simulator's extracted PDF text. Arial covers the supported
    // Latin, Greek and Cyrillic scripts; keep a platform font fallback.
    private static func pdfFont(_ size: CGFloat, bold: Bool = false) -> UIFont {
        UIFont(name: bold ? "Arial-BoldMT" : "ArialMT", size: size)
            ?? (bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size))
    }
    private static func filled(_ value: String) -> Bool { !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private enum Block {
        case text(String, Bool)
        case section(String)
        case photos([String], Int)
        case photoGrid([String], columns: Int, rows: Int, separate: Bool)
        case image(String)
        case signature(String)
        case table([String], [[String]])
        case plan(CloudPlanPage, [CloudNumberedPin], String)
        case reportPhotos([GeneralReportPhoto], [String], Int)
    }
    private struct BandInput {
        let placement:CloudPDFPlacement
        let text:String
        let path:String
        let signature:Bool
    }
    static func export(_ r: InspectionReport) throws -> URL {
        func tr(_ key: String) -> String { PDFTranslation.label(key, language: r.pdfLanguage.isEmpty ? (UserDefaults.standard.string(forKey: "defaultPDFLanguage") ?? "en") : r.pdfLanguage) }
        var blocks: [Block] = [.image(r.logoPath), .text(r.headerText, false), .text(tr("VALVONTAPÖYTÄKIRJA"), true)]
        func field(_ label: String, _ value: String) { if filled(value) { blocks.append(.text(tr(label) + ": " + value, false)) } }
        field("Asiakas", r.customerName); field("Y-tunnus", r.customerBusinessId)
        field("Kohde", r.siteName); field("Osoite", r.siteAddress); field("Tilaaja", r.clientOrRepresentative)
        field("Tilaajan puhelin", r.clientPhone); field("Tilaajan sähköposti", r.clientEmail)
        field("Asentaja", r.installerName); field("Sertifikaatti", r.installerCertificateNumber)
        field("Asentajan puhelin", r.installerPhone); field("Asentajan sähköposti", r.installerEmail)
        field("Työn aloitus", r.workStartDate); field("Työn päättyminen", r.workEndDate)
        blocks.append(.section(tr("ALUSTAT JA TYÖOLOSUHTEET")))
        if r.workInstructionsProvidedAndRead { field("Työohjeet annettu ja luettu", tr("Kyllä")) }
        field("Seinäalusta", r.wallSubstrate); field("Lattia-alusta", r.floorSubstrate)
        field("Lämpötila °C", r.roomTemperatureC); field("Ilman kosteus %", r.relativeHumidityPercent); field("Alustan kosteus %", r.substrateMoisturePercent)
        blocks.append(.section(tr("TUOTTEET")))
        for m in r.materials where filled(m.productName) { blocks.append(.text([tr(m.category), tr(m.surface)].filter { filled($0) }.joined(separator: " ") + ": " + [m.manufacturer, m.productName, m.notes].filter { filled($0) }.joined(separator: " "), false)) }
        field("Lattialämmitys", r.floorHeating); field("Kynnys / kaivo mm", r.thresholdOrDrainLiftMm); field("Kaadot", ([r.floorSlopes] + r.floorSlopeRatios).filter { filled($0) }.joined(separator: ", "))
        field("Seinä m²", r.wallAreaM2); field("Lattia m²", r.floorAreaM2)
        field("Seinän vaadittu menekki", r.wallRequiredWaterproofingConsumptionPerM2); field("Lattian vaadittu menekki", r.floorRequiredWaterproofingConsumptionPerM2)
        field("Seinän menekki l", r.wallWaterproofingConsumptionLitres); field("Lattian menekki l", r.floorWaterproofingConsumptionLitres)
        field("Seinän kuivakalvo mm", r.wallDryFilmThicknessMm); field("Lattian kuivakalvo mm", r.floorDryFilmThicknessMm)
        field("Seinän vähimmäispaksuus mm", r.wallRequiredMinimumThicknessMm); field("Lattian vähimmäispaksuus mm", r.floorRequiredMinimumThicknessMm)
        for f in r.siteFieldValues { if filled(f.value) { blocks.append(.text(f.label + ": " + f.value, false)) } }
        blocks.append(.section(tr("TARKASTUS")))
        field("Tulos", tr(r.inspectionResult)); field("Päivä", r.inspectionDate); field("Lisätiedot", r.additionalNotes)
        field("Tarkastaja", r.inspectorName); field("Sertifikaatti", r.inspectorCertificateNumber)
        field("Puhelin", r.inspectorPhone); field("Sähköposti", r.inspectorEmail)
        blocks.append(.signature(r.signatureImagePath))
        blocks.append(.photos(r.photos.map(\.filePath), 9))
        return try render(blocks, footer: r.footerText, missingPhoto: tr("Missing photo"), name: CloudPDFExchangePolicy.reportName(site:r.siteName,detail:r.siteAddress,title:tr("VALVONTAPÖYTÄKIRJA"),date:r.inspectionDate,fallback:String(r.id.prefix(8))))
    }
    static func export(_ r: GeneralInspectionReport, preview: Bool = false) throws -> URL {
        let language = r.pdfLanguage.isEmpty ? (UserDefaults.standard.string(forKey: "defaultPDFLanguage") ?? "en") : r.pdfLanguage
        func tr(_ key: String) -> String { PDFTranslation.label(key, language: language) }
        let title = r.title(language: language)
        var blocks: [Block] = []
        var bands:[BandInput]=[]
        let layout = r.includesSharedSettings ? r.pdfLayout : nil
        func positioned(_ field:CloudPDFField,_ text:String="",_ path:String="")->Bool {
            guard let p=layout?.placement(field) else {return false}
            if p.enabled && (filled(text) || filled(path)) {
                bands.append(BandInput(placement:p,text:text,path:path,signature:field == .signature))
            }
            return true
        }
        if r.includesSharedSettings {
            if !positioned(.logo,"",r.logoPath) { blocks.append(.image(r.logoPath)) }
            if !positioned(.header,r.headerText) { blocks.append(.text(r.headerText, false)) }
        }
        blocks.append(.text(title, true))
        func field(_ label: String, _ value: String) { if filled(value) { blocks.append(.text(tr(label) + ": " + value, false)) } }
        if r.includesSharedSettings {
            field("Asiakas", r.customerName); field("Y-tunnus", r.customerBusinessId)
            field("Kohde", r.siteName); field("Osoite", r.siteAddress); field("Tilaaja", r.clientOrRepresentative)
            field("Tilaajan puhelin", r.clientPhone); field("Tilaajan sähköposti", r.clientEmail)
        }
        if r.kind != .freeform && r.kind != .custom {
            field("Tarkastuksen tarkoitus", r.purposeAndScope); field("Yleiset havainnot", r.generalObservations)
        }
        let customFields = r.customFields.filter { filled($0.value) }
        if !customFields.isEmpty {
            let heading = r.customFieldsTitle == "OMAT LISÄKENTÄT" ? UniversalEditorLabel.fields.text(language) : r.customFieldsTitle
            if filled(heading) { blocks.append(.section(heading)) }
            for f in customFields {
                blocks.append(.text(filled(f.label) ? f.label + ": " + f.value : f.value, false))
            }
        }
        for section in r.customSections ?? [] {
            let populated = CloudPDFContent.fields(section.fields)
            guard !populated.isEmpty else { continue }
            if filled(section.title) { blocks.append(.text(section.title,true)) }
            for f in populated {
                let label = f.label
                switch f.kind {
                case .heading:
                    if filled(label) { blocks.append(.text(label, true)) }
                case .photos:
                    if !f.attachments.isEmpty {
                        if filled(label) { blocks.append(.text(label, true)) }
                        blocks.append(.photoGrid(f.attachments, columns: f.gridColumns, rows: f.gridRows, separate: f.separatePhotoPages ?? false))
                    }
                case .signature:
                    if !f.attachments.isEmpty {
                        if filled(label) { blocks.append(.text(label, true)) }
                        for path in f.attachments { blocks.append(.signature(path)) }
                    }
                case .table:
                    let table = CloudPDFContent.table(columns:f.columns,rows:f.rows)
                    if !table.rows.isEmpty {
                        if filled(label) { blocks.append(.text(label, true)) }
                        blocks.append(.table(table.columns, table.rows))
                    }
                default:
                    if f.isFilled {
                        let value: String
                        if f.kind == .checkbox {
                            value = f.value == "true" ? CloudCustomWords.yes(language) : CloudCustomWords.no(language)
                        } else if f.kind == .dateTime, let date = ISO8601DateFormatter().date(from: f.value) {
                            let formatter = DateFormatter()
                            formatter.locale = Locale(identifier: language)
                            formatter.dateStyle = .medium
                            formatter.timeStyle = .short
                            value = formatter.string(from: date)
                        } else if f.kind == .multiple {
                            value = f.value.components(separatedBy: .newlines).filter { f.options.contains($0) }.joined(separator: ", ")
                        } else { value = f.value }
                        blocks.append(.text(filled(label) ? label + ": " + value : value, false))
                    }
                }
            }
        }
        let observations = r.observations.enumerated().filter { _, item in
            filled(item.location) || filled(item.description) || filled(item.recommendedAction) || !item.photos.isEmpty || item.planPin != nil
        }
        if !observations.isEmpty && r.kind != .freeform { blocks.append(.section(tr("TARKASTUSKOHTEET"))) }
        for (index, o) in observations {
            blocks.append(.text(String(index + 1) + ". " + o.location, true))
            field("Kuvaus / tilanne", o.description); field("Toimenpiteet / lisätiedot", o.recommendedAction)
            if let pin = o.planPin, pin.valid, let plan = r.planPages?.first(where: { $0.id == pin.pageID }) {
                blocks.append(.text(CloudMediaWords.plans(language) + ": " + plan.title + " · " + String(plan.page + 1) + " · #" + String(index + 1), false))
            }
            for category in ["", "before", "after"] {
                let photos = o.photos.filter { photo in
                    let value = photo.category ?? ""
                    return (["before","after"].contains(value) ? value : "") == category
                }
                if !photos.isEmpty {
                    blocks.append(.text(CloudMediaWords.categoryTitle(category,language),true))
                    for photo in photos {
                        guard let originalIndex = o.photos.firstIndex(where: { $0.id == photo.id }) else { continue }
                        let tag = "#" + String(index + 1) + "." + String(originalIndex + 1)
                        if let plan = r.planPage(for: photo.planPin) {
                            let link = CloudMediaWords.plans(language) + ": " + plan.title + " · " + String(plan.page + 1)
                            let caption = filled(photo.caption) ? photo.caption + " · " : ""
                            blocks.append(.text(tag + " · " + caption + link, false))
                        } else if filled(photo.caption) {
                            blocks.append(.text(tag + " · " + photo.caption, false))
                        }
                    }
                    let badges = photos.map { photo in
                        "#" + String(index + 1) + "." + String((o.photos.firstIndex { $0.id == photo.id } ?? 0) + 1)
                    }
                    blocks.append(.reportPhotos(photos, badges, r.resolvedPhotoCount))
                }
            }
        }
        if r.kind != .freeform && r.kind != .custom { field("Yhteenveto", r.summary) }
        field("Tarkastuspäivä", r.inspectionDate)
        if r.includesSharedSettings {
            for (key,value) in [(CloudPDFField.inspector,r.inspectorName),(.certificate,r.inspectorCertificateNumber),(.phone,r.inspectorPhone),(.email,r.inspectorEmail)] where filled(value) {
                if !positioned(key,tr(key.label)+": "+value) { field(key.label,value) }
            }
            if !positioned(.signature,"",r.signatureImagePath) { blocks.append(.signature(r.signatureImagePath)) }
        }
        let footer = r.includesSharedSettings && !positioned(.footer,r.footerText) ? r.footerText : ""
        for plan in r.planPages ?? [] {
            blocks.append(.plan(plan, r.numberedPins.filter { $0.pin.pageID == plan.id }, language))
        }
        let name = CloudPDFExchangePolicy.reportName(site:r.includesSharedSettings ? r.siteName : "",
            detail:r.includesSharedSettings ? r.siteAddress : "",title:title,date:r.inspectionDate,fallback:String(r.id.prefix(8)))
        let marked = Set(r.observations.flatMap(\.photos).map(\.annotatedPath).filter { !$0.isEmpty })
        return try render(blocks, footer:footer, missingPhoto:tr("Missing photo"),name:name,paper:r.resolvedPaper,quality:CloudPDFOptions.quality,marked:marked,preview:preview,bands:bands,pageNumbers:r.pdfLayout?.pageNumbers ?? true)
    }
    private static func render(_ blocks: [Block], footer: String, missingPhoto: String, name: String,
                               paper: CloudPDFPaper = .a4, quality: CloudPDFQuality = .high,
                               marked: Set<String> = [], preview: Bool = false,
                               bands:[BandInput]=[],pageNumbers:Bool=true) throws -> URL {
        let page = paper.bounds
        let width = page.width - 72
        let columnWidth=(width-12)/2
        let font=pdfFont(10)
        struct BandItem { let placement:CloudPDFPlacement;let text:String;let image:UIImage?;let height:CGFloat }
        let items:[BandItem]=try bands.map { item in
            var image:UIImage?
            if filled(item.path) {
                guard let original=PhotoFiles.image(item.path),original.size.width>0,original.size.height>0 else {throw CocoaError(.fileReadCorruptFile)}
                if item.signature {
                    guard let cg=original.cgImage else {throw CocoaError(.fileReadCorruptFile)}
                    image=UIImage(cgImage:try SignatureRaster.whiteBackground(cg),scale:original.scale,orientation:original.imageOrientation)
                } else {image=original}
            }
            let h=item.text.isEmpty ? 0 : ceil((item.text as NSString).boundingRect(with:CGSize(width:columnWidth,height:10000),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:font],context:nil).height)
            return BandItem(placement:item.placement,text:item.text,image:image,height:h+(image == nil ? 0 : 56)+6)
        }
        func bandHeight(_ bottom:Bool)->CGFloat {
            [false,true].map {right in items.filter{$0.placement.bottom==bottom && $0.placement.right==right}.reduce(CGFloat.zero){$0+$1.height}}.max() ?? 0
        }
        let top=36+bandHeight(false)
        let bottom=page.height-72-bandHeight(true)
        guard bottom-top>=320 else {throw CocoaError(.fileWriteOutOfSpace)}
        typealias Draw = () -> Void
        var pages: [[Draw]] = [[]]
        var y: CGFloat = top
        var photosOnPage = 0
        var renderFailure: Error?
        func next() { pages.append([]); y = top; photosOnPage = 0 }
        func reserve(_ h: CGFloat) -> CGFloat { if y + h > bottom + 0.001 { next() }; let top = y; y += h; return top }
        func image(_ img: UIImage, _ rect: CGRect) {
            guard img.size.width > 0, img.size.height > 0, rect.width > 0, rect.height > 0 else { renderFailure = CocoaError(.fileReadCorruptFile); return }
            let scale = min(rect.width / img.size.width, rect.height / img.size.height)
            let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
            img.draw(in: CGRect(x: rect.midX-size.width/2, y: rect.midY-size.height/2, width: size.width, height: size.height))
        }
        // Layout every cell with TextKit, then split tall rows over pages.
        // Cell borders and repeated table headers are drawn on each page.
        func cellLines(_ text: String, width: CGFloat, font: UIFont) -> [String] {
            guard !text.isEmpty else { return [""] }
            let storage = NSTextStorage(string: text, attributes: [.font: font])
            let manager = NSLayoutManager()
            let container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
            container.lineFragmentPadding = 0
            manager.addTextContainer(container)
            storage.addLayoutManager(manager)
            let glyphs = manager.glyphRange(for: container)
            var lines: [String] = []
            manager.enumerateLineFragments(forGlyphRange: glyphs) { _, _, _, range, _ in
                let chars = manager.characterRange(forGlyphRange: range, actualGlyphRange: nil)
                lines.append((text as NSString).substring(with: chars).trimmingCharacters(in: .newlines))
            }
            return lines.isEmpty ? [""] : lines
        }
        func drawTable(_ columns: [String], _ rows: [[String]]) {
            guard !columns.isEmpty else { return }
            let cw = width / CGFloat(columns.count)
            let lineHeight: CGFloat = 12
            let inset: CGFloat = 4
            let normal = pdfFont(9)
            let bold = pdfFont(9, bold: true)
            func prepare(_ cells: [String], header: Bool) -> [[String]] {
                let font = header ? bold : normal
                return columns.indices.map { index in
                    cellLines(index < cells.count ? cells[index] : "", width: max(8, cw - inset * 2), font: font)
                }
            }
            let header = prepare(columns, header: true)
            let headerCount = header.map(\.count).max() ?? 1
            let repeatHeader = headerCount <= 6
            func drawSlice(_ cells: [[String]], start: Int, count: Int, isHeader: Bool) {
                let h = CGFloat(count) * lineHeight + inset * 2
                let top = reserve(h)
                for col in columns.indices {
                    let x = 36 + CGFloat(col) * cw
                    let rect = CGRect(x: x, y: top, width: cw, height: h)
                    let lines = Array(cells[col].dropFirst(start).prefix(count))
                    pages[pages.count - 1].append {
                        if isHeader {
                            UIColor(white: 0.94, alpha: 1).setFill()
                            UIRectFill(rect)
                        }
                        UIColor(white: 0.65, alpha: 1).setStroke()
                        UIBezierPath(rect: rect).stroke()
                        let attrs: [NSAttributedString.Key: Any] = [
                            .font: isHeader ? bold : normal, .foregroundColor: UIColor.black
                        ]
                        for (i, line) in lines.enumerated() {
                            (line as NSString).draw(at: CGPoint(x: x + inset, y: top + inset + CGFloat(i) * lineHeight), withAttributes: attrs)
                        }
                    }
                }
            }
            func capacity() -> Int { max(0, Int((bottom - y - inset * 2) / lineHeight)) }
            func newTablePage() {
                next()
                if repeatHeader { drawSlice(header, start: 0, count: headerCount, isHeader: true) }
            }
            if repeatHeader && capacity() < headerCount + 2 && !pages.last!.isEmpty { next() }
            var hStart = 0
            while hStart < headerCount {
                if capacity() == 0 { next() }
                let count = min(headerCount - hStart, capacity())
                drawSlice(header, start: hStart, count: count, isHeader: true)
                hStart += count
            }
            for row in rows {
                let cells = prepare(row, header: false)
                let total = cells.map(\.count).max() ?? 1
                var start = 0
                while start < total {
                    if capacity() == 0 { newTablePage() }
                    let count = min(total - start, capacity())
                    drawSlice(cells, start: start, count: count, isHeader: false)
                    start += count
                }
            }
            y += 8
        }
        func exportPhoto(_ path: String, slot: CGRect) -> UIImage? {
            guard quality == .ordinary, !marked.contains(path),
                  path == URL(fileURLWithPath: path).lastPathComponent,
                  !path.lowercased().hasPrefix("marked_"),
                  ["jpg", "jpeg"].contains(URL(fileURLWithPath: path).pathExtension.lowercased()) else {
                return PhotoFiles.image(path)
            }
            let url = PhotoFiles.directory.appendingPathComponent(path)
            guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
                  let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
                  let w = info[kCGImagePropertyPixelWidth] as? NSNumber,
                  let h = info[kCGImagePropertyPixelHeight] as? NSNumber else { return PhotoFiles.image(path) }
            let scale = min(1.0, max(Double(slot.width) * 6 / max(1, w.doubleValue), Double(slot.height) * 6 / max(1, h.doubleValue)))
            if scale >= 1 { return PhotoFiles.image(path) }
            let target = max(1, Int(ceil(max(w.doubleValue, h.doubleValue) * scale)))
            let options: [CFString: Any] = [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: target
            ]
            return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary).map { UIImage(cgImage: $0) } ?? PhotoFiles.image(path)
        }
        func drawPhotos(_ paths: [String], columns: Int, rows: Int, separate: Bool, labels: [String] = []) {
            guard !paths.isEmpty else { return }
            if separate && !pages.last!.isEmpty { next() }
            let gap: CGFloat = 6
            let cellWidth = (width - CGFloat(columns - 1) * gap) / CGFloat(columns)
            let fullHeight = bottom - top
            let maxHeight = (fullHeight - CGFloat(rows - 1) * gap) / CGFloat(rows)
            let capacity = columns * rows
            var start = 0
            while start < paths.count {
                if photosOnPage >= capacity || bottom - y < maxHeight * 0.8 { next() }
                let allowed = min(columns, capacity - photosOnPage, paths.count - start)
                guard allowed > 0 else { next(); continue }
                let height = min(maxHeight, bottom - y)
                let top = reserve(height)
                for (i, path) in paths[start..<(start + allowed)].enumerated() {
                    let rect = CGRect(x: 36 + CGFloat(i) * (cellWidth + gap), y: top, width: cellWidth, height: height)
                    let label = labels.indices.contains(start + i) ? labels[start + i] : nil
                    pages[pages.count - 1].append {
                        autoreleasepool {
                            if let img = exportPhoto(path, slot: rect) { image(img, rect) }
                            else { renderFailure = NSError(domain:"CloudPDF",code:1,userInfo:[NSLocalizedDescriptionKey:missingPhoto]) }
                            if let label {
                                let attrs: [NSAttributedString.Key: Any] = [.font: pdfFont(10, bold: true), .foregroundColor: UIColor.black]
                                let width = max(25, ceil((label as NSString).size(withAttributes: attrs).width) + 6)
                                let badge = CGRect(x: rect.minX + 4, y: rect.minY + 4, width: width, height: 18)
                                UIColor.white.setFill(); UIRectFill(badge)
                                (label as NSString).draw(at: CGPoint(x: badge.minX + 3, y: badge.minY + 2), withAttributes: attrs)
                            }
                        }
                    }
                }
                photosOnPage += allowed
                start += allowed
                y += gap
            }
            if separate { y = bottom }
        }
        var pendingSection: String?
        var visible: [Block] = []
        for block in blocks {
            if case let .section(title) = block { pendingSection = title; continue }
            switch block {
            case let .text(value, _): guard filled(value) else { continue }
            case let .photos(paths, _), let .photoGrid(paths, _, _, _): guard !paths.isEmpty else { continue }
            case let .image(path): guard filled(path) else { continue }
            case let .signature(path): guard filled(path) else { continue }
            case let .table(columns, rows): guard !columns.isEmpty && !rows.isEmpty else { continue }
            case let .reportPhotos(photos, _, _): guard !photos.isEmpty else { continue }
            case .plan: break
            case .section: continue
            }
            if let title = pendingSection { visible.append(.text(title, true)); pendingSection = nil }
            visible.append(block)
        }
        for block in visible {
            switch block {
            case .section: continue
            case let .table(columns, rows):
                drawTable(columns, rows)
            case let .text(value, heading):
                guard filled(value) else { continue }
                let attrs: [NSAttributedString.Key: Any] = [.font: heading ? pdfFont(15, bold: true) : pdfFont(11), .foregroundColor: UIColor.black]
                let storage = NSTextStorage(string: value, attributes: attrs)
                let manager = NSLayoutManager()
                let container = NSTextContainer(size: CGSize(width: width, height: .greatestFiniteMagnitude))
                container.lineFragmentPadding = 0
                manager.addTextContainer(container); storage.addLayoutManager(manager)
                let glyphs = manager.glyphRange(for: container)
                manager.enumerateLineFragments(forGlyphRange: glyphs) { _, used, _, range, _ in
                    let top = reserve(ceil(used.height))
                    let chars = manager.characterRange(forGlyphRange: range, actualGlyphRange: nil)
                    let line = (value as NSString).substring(with: chars)
                    pages[pages.count-1].append { (line as NSString).draw(at: CGPoint(x: 36, y: top), withAttributes: attrs) }
                }
                y += heading ? 9 : 4
            case let .image(path):
                guard let img = PhotoFiles.image(path) else { throw CocoaError(.fileReadCorruptFile) }
                let top = reserve(70)
                pages[pages.count-1].append { image(img, CGRect(x: 36, y: top, width: 180, height: 62)) }
            case let .signature(path):
                guard let original = PhotoFiles.image(path), let cg = original.cgImage else { throw CocoaError(.fileReadCorruptFile) }
                let img = UIImage(cgImage: try SignatureRaster.whiteBackground(cg), scale: original.scale, orientation: original.imageOrientation)
                let top = reserve(70)
                pages[pages.count-1].append { image(img, CGRect(x: 36, y: top, width: 180, height: 62)) }
            case let .photos(paths, count):
                let grid = CloudPDFOptions.grid(count)
                drawPhotos(paths, columns: grid.columns, rows: grid.rows, separate: false)
            case let .photoGrid(paths, columns, rows, separate):
                drawPhotos(paths, columns: columns, rows: rows, separate: separate)
            case let .reportPhotos(photos, labels, count):
                let grid = CloudPDFOptions.grid(count)
                drawPhotos(photos.map { photo in
                    !photo.annotatedPath.isEmpty ? photo.annotatedPath : photo.filePath
                }, columns:grid.columns,rows:grid.rows,separate:false,labels:labels)
            case let .plan(plan, pins, language):
                if !pages.last!.isEmpty { next() }
                let heading = CloudMediaWords.plans(language) + " · " + plan.title + " · " + String(plan.page+1)
                let headingLines = cellLines(heading, width: width, font: pdfFont(12, bold: true))
                for line in headingLines {
                    let top = reserve(16)
                    pages[pages.count-1].append { (line as NSString).draw(at:CGPoint(x:36,y:top),withAttributes:[.font:pdfFont(12, bold: true),.foregroundColor:UIColor.black]) }
                }
                y += 6
                // Move the image to a new page if the complete heading occupies the remaining body.
                if bottom-y < 110 { next() }
                let area = CGRect(x:36,y:y,width:width,height:bottom-y-10)
                let path = plan.displayPath
                pages[pages.count-1].append {
                    guard let img = PhotoFiles.image(path), img.size.width > 0, img.size.height > 0 else {
                        renderFailure = NSError(domain:"CloudPDF",code:1,userInfo:[NSLocalizedDescriptionKey:missingPhoto]); return
                    }
                    let scale = min(area.width/img.size.width,area.height/img.size.height)
                    let size = CGSize(width:img.size.width*scale,height:img.size.height*scale)
                    let rect = CGRect(x:area.midX-size.width/2,y:area.midY-size.height/2,width:size.width,height:size.height)
                    img.draw(in:rect)
                    for item in pins where item.pin.valid {
                        let center = CGPoint(x:rect.minX+CGFloat(item.pin.x)*rect.width,y:rect.minY+CGFloat(item.pin.y)*rect.height)
                        let attrs: [NSAttributedString.Key:Any] = [.font:pdfFont(10, bold: true),.foregroundColor:UIColor.white]
                        let number = item.label as NSString
                        let textSize = number.size(withAttributes:attrs)
                        let radius = max(9,textSize.width/2+3)
                        UIColor.systemRed.setFill()
                        UIBezierPath(ovalIn:CGRect(x:center.x-radius,y:center.y-radius,width:radius*2,height:radius*2)).fill()
                        number.draw(at:CGPoint(x:center.x-textSize.width/2,y:center.y-textSize.height/2),withAttributes:attrs)
                    }
                }
                y = bottom
                if filled(plan.comment) {
                    next()
                    let lines = cellLines(CloudMediaWords.comment(language)+": "+plan.comment,width:width,font:pdfFont(11))
                    for line in lines {
                        let top = reserve(15)
                        pages[pages.count-1].append { (line as NSString).draw(at:CGPoint(x:36,y:top),withAttributes:[.font:pdfFont(11),.foregroundColor:UIColor.black]) }
                    }
                }
            }
        }
        guard (1...200).contains(pages.count) else { throw CocoaError(.fileWriteOutOfSpace) }
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        let data = renderer.pdfData { context in
            for (index, draws) in pages.enumerated() {
                context.beginPage()
                UIColor.white.setFill(); UIRectFill(page)
                UIColor.black.setFill()
                draws.forEach { $0() }
                for isBottom in [false,true] {
                    for right in [false,true] {
                        let x=right ? page.width-36-columnWidth : 36
                        var y=isBottom ? bottom : 36
                        for item in items where item.placement.bottom==isBottom && item.placement.right==right && item.placement.pages.visible(index+1,pages.count) {
                            if let img=item.image {
                                let f=min(columnWidth/img.size.width,52/img.size.height)
                                let w=img.size.width*f,h=img.size.height*f
                                img.draw(in:CGRect(x:right ? x+columnWidth-w : x,y:y,width:w,height:h))
                            }
                            if !item.text.isEmpty {
                                let style=NSMutableParagraphStyle();style.alignment=right ? .right : .left
                                let shift:CGFloat=item.image == nil ? 0 : 56
                                (item.text as NSString).draw(with:CGRect(x:x,y:y+shift,width:columnWidth,height:item.height-shift),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:font,.foregroundColor:UIColor.black,.paragraphStyle:style],context:nil)
                            }
                            y+=item.height
                        }
                    }
                }
                let attrs: [NSAttributedString.Key: Any] = [.font: pdfFont(9),.foregroundColor:UIColor.black]
                if index == pages.count-1 && filled(footer) { (footer as NSString).draw(in: CGRect(x: 36, y: page.height - 64, width: width, height: 30), withAttributes: attrs) }
                if pageNumbers { ("\(index+1)/\(pages.count)" as NSString).draw(at: CGPoint(x: page.width-65, y: page.height - 28), withAttributes: attrs) }
            }
        }
        if let renderFailure { throw renderFailure }
        guard !data.isEmpty, data.count <= 100 * 1024 * 1024,
              let verified = PDFDocument(data:data), verified.pageCount == pages.count else { throw CocoaError(.fileWriteUnknown) }
        let directory = preview ? FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true) : try PDFArchive.directory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return try CloudPDFExchangePolicy.storeSnapshot(data, name: name, directory: directory)
    }
}
