import Foundation

@main
struct CloudPDFExchangeTests {
    static func main() {
        let p = CloudPDFExchangePolicy.self
        precondition(p.reportName(site:"  Kohde A ",detail:"Asunto 12",title:"Tarkastuspöytäkirja",date:"2026-12-16",fallback:"ID") == "Kohde A_Asunto 12_Tarkastuspöytäkirja_2026-12-16")
        precondition(p.reportName(site:"Äänekoski",detail:"äänekoski",title:"Report",date:"",fallback:"ID") == "Äänekoski_Report")
        precondition(p.reportName(site:"",detail:"",title:"Свободный документ",date:"2026-12-16",fallback:"ID") == "Свободный документ_2026-12-16")
        precondition(p.reportName(site:"",detail:"",title:"",date:"",fallback:"ID") == "ID")
        precondition(p.decide(local: nil, remote: nil) == .unchanged)
        precondition(p.decide(local: "same", remote: "same") == .unchanged)
        precondition(p.decide(local: "a", remote: nil) == .upload)
        precondition(p.decide(local: nil, remote: "b") == .download)
        precondition(p.decide(local: "a", remote: "b") == .conflict)
        for name in ["", " ", ".", "..", ".hidden.pdf", "tarkastus-pending-123.pdf", "a/b.pdf", "a\\b.pdf"] {
            precondition(!p.validName(name), "Unsafe name: " + name)
        }
        for name in ["Report.pdf", "Отчёт.pdf", "Tarkastus.PDF", "Kohde 1.pdf"] {
            precondition(p.isPDF(name), "Valid name: " + name)
        }
        precondition(!p.isPDF("private.json"))
        // Cross-platform staging and draft names must never enter the finished PDF archive.
        for name in ["TARKASTUS-PENDING-x.PDF", "tarkastus-pdf-upload-x.pdf", "TARKASTUS-PDF-UPLOAD-x.PDF", "DRAFT-TarkastusPro-x.pdf", "draft-test.pdf", " report.pdf", "report.pdf ", "bad\nname.pdf", ".pdf", "nested/report.pdf"] {
            precondition(!CloudPDFExchangePolicy.isPDF(name), "Unsafe shared PDF name: " + name)
        }
        for name in ["Report.PDF", "Отчёт.pdf", "Kohde 1.pdf", "Äänekoski.pdf"] {
            precondition(CloudPDFExchangePolicy.isPDF(name), "Valid shared PDF name: " + name)
        }
        precondition(!p.isPDF("photo.jpg"))
        precondition(p.validPDF(Data("%PDF-1.7".utf8)))
        precondition(!p.validPDF(Data("not a PDF".utf8)))
        let fm = FileManager.default
        let root = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        do {
            try fm.createDirectory(at: root, withIntermediateDirectories: true)
            defer { try? fm.removeItem(at: root) }
            let first = Data("%PDF-1.7 first".utf8)
            let second = Data("%PDF-1.7 second".utf8)
            let a = try p.storeSnapshot(first, name: "Report/site", directory: root)
            let b = try p.storeSnapshot(second, name: "Report/site", directory: root)
            precondition(a.lastPathComponent == "Report_site.pdf")
            precondition(b.lastPathComponent == "Report_site_2.pdf")
            let original = try Data(contentsOf: a)
            precondition(original == first)
            let next = try Data(contentsOf: b)
            precondition(next == second)
            let long = try p.storeSnapshot(first, name: String(repeating: "α", count: 300), directory: root)
            precondition(long.lastPathComponent.utf8.count < 255)
            let names = try fm.contentsOfDirectory(atPath: root.path)
            precondition(names.allSatisfy(p.isPDF))
        } catch { fatalError("PDF snapshot test failed: \(error)") }
        print("Shared PDF exchange policy OK")
    }
}
