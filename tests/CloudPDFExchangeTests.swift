import Foundation

@main
struct CloudPDFExchangeTests {
    static func main() {
        let p = CloudPDFExchangePolicy.self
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
        precondition(!p.isPDF("photo.jpg"))
        precondition(p.validPDF(Data("%PDF-1.7".utf8)))
        precondition(!p.validPDF(Data("not a PDF".utf8)))
        print("Shared PDF exchange policy OK")
    }
}
