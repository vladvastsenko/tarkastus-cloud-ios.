import Foundation

@main
struct CloudTemplateExchangeTests {
    static func main() throws {
        let empty = CloudCustomField(label:"Empty",value:" \n ")
        let heading = CloudCustomField(label:"Unused heading",kind:.heading)
        let zero = CloudCustomField(label:"Zero",kind:.number,value:"0")
        let no = CloudCustomField(label:"Explicit no",kind:.checkbox,value:"false")
        let unset = CloudCustomField(label:"Unset",kind:.checkbox)
        precondition(CloudPDFContent.fields([heading,empty,unset]).isEmpty)
        precondition(CloudPDFContent.fields([heading,empty,zero,no,heading,unset]).map(\.label) == ["Unused heading","Zero","Explicit no"])
        let table=CloudPDFContent.table(columns:["A","B","C"],rows:[[" ","",""],["0","","No"],["","","yes"]])
        precondition(table.columns == ["A","C"] && table.rows == [["0","No"],["","yes"]])
        var layout=CloudPDFLayout()
        precondition(layout.placement(.signature)==nil)
        let p=CloudPDFLayout.suggested(.signature)
        precondition(p.bottom && p.right && p.pages.visible(3,3) && !p.pages.visible(1,3))
        layout.set(.signature,p)
        layout.set(.email,.init(enabled:false))
        let restored=try JSONDecoder().decode(CloudPDFLayout.self,from:JSONEncoder().encode(layout))
        precondition(restored==layout && restored.placement(.email)?.enabled==false)
        layout.set(.signature,nil)
        precondition(layout.placement(.signature)==nil)
        let json = """
        {"version":1,"templates":[{"id":"android-template","title":"Test","sections":[{"id":"s","title":"Measurements","fields":[{"id":"f1","label":"Notes","kind":"TEXT","required":true,"options":[],"defaultValue":"Example","photoColumns":2,"photoRows":2,"separatePhotoPages":false},{"id":"f2","label":"Photos","kind":"PHOTOS","required":false,"options":[],"defaultValue":"","photoColumns":3,"photoRows":3,"separatePhotoPages":true},{"id":"f3","label":"When","kind":"DATE_TIME","required":false,"options":[],"defaultValue":"2026-12-15 09:30","photoColumns":2,"photoRows":2,"separatePhotoPages":false}]}]}]}
        """
        let data = Data(json.utf8)
        let wire = try CloudTemplateExchange.decode(data)
        let sections = try CloudTemplateExchange.localSections(wire.templates[0])
        precondition(sections[0].fields[0].kind == .shortText)
        precondition(sections[0].fields[0].required)
        precondition(sections[0].fields[1].gridColumns == 3)
        precondition(sections[0].fields[1].separatePhotoPages == true)
        precondition(sections[0].fields[2].isFilled)
        var edited = sections
        edited[0].fields[1].attachments = ["private-image.jpg"]
        let exported = CloudTemplateExchange(templates: [
            CloudTemplateExchange.makeTemplate(id: "ios-template", title: "Test", sections: edited)
        ])
        let bytes = try exported.encode()
        let roundTrip = try CloudTemplateExchange.decode(bytes)
        precondition(roundTrip.templates[0].sections[0].fields[0].kind == "TEXT")
        precondition(roundTrip.templates[0].sections[0].fields[2].defaultValue == "2026-12-15 09:30")
        precondition(!String(decoding: bytes, as: UTF8.self).contains("private-image.jpg"))
        var invalid = wire
        invalid.version = 2
        do { _ = try invalid.encode(); fatalError("accepted unknown version") } catch {}
        invalid = wire
        invalid.templates[0].sections[0].fields[1].id = "f1"
        do { _ = try invalid.encode(); fatalError("accepted duplicate field ID") } catch {}
        invalid = wire
        invalid.templates[0].sections[0].fields[0].kind = "UNKNOWN"
        do { _ = try invalid.encode(); fatalError("accepted unknown field type") } catch {}
        for count in CloudPDFOptions.photoCounts {
            let grid = CloudPDFOptions.grid(count)
            precondition(grid.columns * grid.rows == count)
        }
        precondition(CloudPDFOptions.grid(0).columns == 2)
        precondition(CloudPDFOptions.grid(0).rows == 2)
        precondition(abs(CloudPDFPaper.a4.bounds.width - 595.28) < 0.01)
        precondition(abs(CloudPDFPaper.a3.bounds.height - 1190.55) < 0.01)
        let pin = CloudPlanPin(pageID: "page", x: 0.25, y: 0.8)
        precondition(pin.valid)
        precondition(!CloudPlanPin(pageID: "page", x: -0.01, y: 0.8).valid)
        precondition(!CloudPlanPin(pageID: "page", x: .infinity, y: 0.5).valid)
        let pinRoundTrip = try JSONDecoder().decode(CloudPlanPin.self, from: JSONEncoder().encode(pin))
        precondition(pinRoundTrip == pin)
        print("Cloud template exchange, PDF option and plan pin tests passed")
    }
}
