import Foundation

enum CloudCollectionPolicy {
    struct Key: Hashable {
        let customer: String
        let site: String
    }
    static func key(_ report: GeneralInspectionReport) -> Key {
        let customer = report.customerId.isEmpty ? "manual:" + CloudReportSearch.normalize(report.customerName) : "id:" + report.customerId
        let name = CloudReportSearch.normalize(report.siteName)
        let address = CloudReportSearch.normalize(report.siteAddress)
        let site: String
        if !report.siteId.isEmpty { site = "id:" + report.siteId }
        else if !address.isEmpty { site = "address:" + address + "|name:" + name }
        else if !name.isEmpty { site = "name:" + name }
        else { site = "report:" + report.id }
        return Key(customer: customer, site: site)
    }
}
enum CloudCollectionWords {
    static func title(_ l: String) -> String {
        CloudCustomWords.pick(l, ["Combined report","Yhdistelmäraportti","Samlad rapport","Samlerapport","Samlet rapport","Koondaruanne","Apvienotais pārskats","Bendra ataskaita","Сводный отчёт","Sammelbericht","Rapport consolidé","Informe combinado","Rapporto riepilogativo","Raport zbiorczy","Gecombineerd rapport","Relatório combinado","Souhrnná zpráva","Súhrnná správa","Összesített jelentés","Raport combinat","Обобщен отчет","Zbirno izvješće","Zbirno poročilo","Συγκεντρωτική αναφορά","Зведений звіт"])
    }
    static func contents(_ l: String) -> String {
        CloudCustomWords.pick(l, ["Contents","Sisällysluettelo","Innehåll","Innhold","Indhold","Sisukord","Saturs","Turinys","Оглавление","Inhaltsverzeichnis","Sommaire","Índice","Indice","Spis treści","Inhoudsopgave","Índice","Obsah","Obsah","Tartalomjegyzék","Cuprins","Съдържание","Sadržaj","Kazalo","Περιεχόμενα","Зміст"])
    }
    static func instruction(_ l: String) -> String {
        CloudCustomWords.pick(l, ["Select reports for the same site.","Valitse saman kohteen raportit.","Välj rapporter för samma objekt.","Velg rapporter for samme objekt.","Vælg rapporter for samme objekt.","Vali sama objekti aruanded.","Izvēlieties viena objekta pārskatus.","Pasirinkite to paties objekto ataskaitas.","Выберите отчёты одного объекта.","Berichte desselben Objekts auswählen.","Sélectionnez les rapports du même site.","Seleccione informes del mismo sitio.","Selezionare i rapporti dello stesso sito.","Wybierz raporty tego samego obiektu.","Selecteer rapporten van dezelfde locatie.","Selecione relatórios do mesmo local.","Vyberte zprávy stejného objektu.","Vyberte správy rovnakého objektu.","Válassza ki ugyanazon helyszín jelentéseit.","Selectați rapoartele aceluiași obiectiv.","Изберете отчети за същия обект.","Odaberite izvješća istog objekta.","Izberite poročila istega objekta.","Επιλέξτε αναφορές του ίδιου έργου.","Виберіть звіти одного об’єкта."])
    }
}
