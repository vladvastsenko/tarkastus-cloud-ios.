import UIKit
import Foundation

enum ReportPDF {
    private static let page = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
    private static func filled(_ value: String) -> Bool { !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private enum Block {
        case text(String, Bool)
        case section(String)
        case photos([String], Int)
        case image(String)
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
        blocks.append(.image(r.signatureImagePath))
        blocks.append(.photos(r.photos.map(\.filePath), 9))
        return try render(blocks, footer: r.footerText, missingPhoto: tr("Missing photo"), name: "valvontapoytakirja_" + (r.siteAddress.isEmpty ? r.siteName : r.siteAddress))
    }
    static func export(_ r: GeneralInspectionReport) throws -> URL {
        let language = r.pdfLanguage.isEmpty ? (UserDefaults.standard.string(forKey: "defaultPDFLanguage") ?? "en") : r.pdfLanguage
        func tr(_ key: String) -> String { PDFTranslation.label(key, language: language) }
        let title = r.title(language: language)
        var blocks: [Block] = []
        if r.includesSharedSettings {
            blocks.append(.image(r.logoPath))
            blocks.append(.text(r.headerText, false))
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
            if filled(section.title) { blocks.append(.section(section.title)) }
            for f in section.fields {
                let label = f.label
                switch f.kind {
                case .heading:
                    if filled(label) { blocks.append(.text(label, true)) }
                case .photos:
                    if !f.attachments.isEmpty {
                        if filled(label) { blocks.append(.text(label, true)) }
                        blocks.append(.photos(f.attachments, 4))
                    }
                case .signature:
                    if !f.attachments.isEmpty {
                        if filled(label) { blocks.append(.text(label, true)) }
                        for path in f.attachments { blocks.append(.image(path)) }
                    }
                case .table:
                    let rows = f.rows.filter { row in row.contains { filled($0) } }
                    if !rows.isEmpty {
                        if filled(label) { blocks.append(.text(label, true)) }
                        blocks.append(.text(f.columns.joined(separator: "  |  "), true))
                        for row in rows {
                            let cells = Array((row + Array(repeating: "", count: f.columns.count)).prefix(f.columns.count))
                            blocks.append(.text(cells.joined(separator: "  |  "), false))
                        }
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
        let observations = r.observations.filter { filled($0.location) || filled($0.description) || filled($0.recommendedAction) || !$0.photos.isEmpty }
        if !observations.isEmpty && r.kind != .freeform { blocks.append(.section(tr("TARKASTUSKOHTEET"))) }
        for o in observations {
            blocks.append(.text(o.location, true))
            field("Kuvaus / tilanne", o.description); field("Toimenpiteet / lisätiedot", o.recommendedAction)
            blocks.append(.photos(o.photos.map { $0.annotatedPath.isEmpty ? $0.filePath : $0.annotatedPath }, 4))
        }
        if r.kind != .freeform && r.kind != .custom { field("Yhteenveto", r.summary) }
        field("Tarkastuspäivä", r.inspectionDate)
        if r.includesSharedSettings {
            field("Tarkastaja", r.inspectorName); field("Sertifikaatti", r.inspectorCertificateNumber)
            field("Puhelin", r.inspectorPhone); field("Sähköposti", r.inspectorEmail)
            blocks.append(.image(r.signatureImagePath))
        }
        let detail = r.includesSharedSettings ? (r.siteAddress.isEmpty ? r.siteName : r.siteAddress) : ""
        let suffix = detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "_" + String(r.id.prefix(8)) : "_" + detail
        return try render(blocks, footer: r.includesSharedSettings ? r.footerText : "", missingPhoto: tr("Missing photo"), name: title + suffix)
    }
    private static func render(_ blocks: [Block], footer: String, missingPhoto: String, name: String) throws -> URL {
        typealias Draw = () -> Void
        var pages: [[Draw]] = [[]]
        var y: CGFloat = 36
        let width = page.width - 72
        func next() { pages.append([]); y = 36 }
        func reserve(_ h: CGFloat) -> CGFloat { if y + h > 770 { next() }; let top = y; y += h; return top }
        func image(_ img: UIImage, _ rect: CGRect) {
            let scale = min(rect.width / img.size.width, rect.height / img.size.height)
            let size = CGSize(width: img.size.width * scale, height: img.size.height * scale)
            img.draw(in: CGRect(x: rect.midX-size.width/2, y: rect.midY-size.height/2, width: size.width, height: size.height))
        }
        var pendingSection: String?
        var visible: [Block] = []
        for block in blocks {
            if case let .section(title) = block { pendingSection = title; continue }
            switch block {
            case let .text(value, _): guard filled(value) else { continue }
            case let .photos(paths, _): guard !paths.isEmpty else { continue }
            case let .image(path): guard filled(path), PhotoFiles.image(path) != nil else { continue }
            case .section: continue
            }
            if let title = pendingSection { visible.append(.text(title, true)); pendingSection = nil }
            visible.append(block)
        }
        for block in visible {
            switch block {
            case .section: continue
            case let .text(value, heading):
                guard filled(value) else { continue }
                let attrs: [NSAttributedString.Key: Any] = [.font: heading ? UIFont.boldSystemFont(ofSize: 15) : UIFont.systemFont(ofSize: 11)]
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
                guard let img = PhotoFiles.image(path) else { continue }
                let top = reserve(70)
                pages[pages.count-1].append { image(img, CGRect(x: 36, y: top, width: 180, height: 62)) }
            case let .photos(paths, count):
                guard !paths.isEmpty else { continue }
                if count == 9 && !pages.last!.isEmpty { next() }
                let columns = count == 9 ? 3 : 2
                let w = (width - CGFloat(columns-1)*8)/CGFloat(columns)
                let h: CGFloat = count == 9 ? 220 : 330
                for start in stride(from: 0, to: paths.count, by: columns) {
                    let top = reserve(h+8)
                    for (i,path) in paths[start..<min(start+columns, paths.count)].enumerated() {
                        let rect = CGRect(x: 36+CGFloat(i)*(w+8), y: top, width: w, height: h)
                        pages[pages.count-1].append {
                            if let img = PhotoFiles.image(path) { image(img, rect) }
                            else { (missingPhoto as NSString).draw(at: rect.origin, withAttributes: [.font: UIFont.systemFont(ofSize: 10)]) }
                        }
                    }
                }
            }
        }
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        let data = renderer.pdfData { context in
            for (index, draws) in pages.enumerated() {
                context.beginPage()
                draws.forEach { $0() }
                let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.systemFont(ofSize: 9)]
                if index == pages.count-1 && filled(footer) { (footer as NSString).draw(in: CGRect(x: 36, y: 778, width: width, height: 30), withAttributes: attrs) }
                ("\(index+1)/\(pages.count)" as NSString).draw(at: CGPoint(x: page.width-65, y: 814), withAttributes: attrs)
            }
        }
        let safe = name.components(separatedBy: CharacterSet(charactersIn: "/\\:*?\"<>|").union(.controlCharacters)).joined(separator: "_")
        let directory = try PDFArchive.directory()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let url = directory.appendingPathComponent(safe + ".pdf")
        try data.write(to: url, options: .atomic)
        return url
    }
}
