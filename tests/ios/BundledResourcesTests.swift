import XCTest
import UIKit
@testable import TarkastusCloud

final class BundledResourcesTests: XCTestCase {
    func testBrandArtworkIsActuallyBundled() {
        for name in ["CloudWelcome", "CloudHeaderIcon"] {
            guard let image = UIImage(named: name) else {
                XCTFail("Missing brand asset: " + name)
                continue
            }
            XCTAssertGreaterThan(image.size.width, 0)
            XCTAssertGreaterThan(image.size.height, 0)
        }
    }

    func testLanguageResourcesAreActuallyBundled() {
        let suite = Set("en fi sv nb da et lv lt ru de fr es it pl nl pt cs sk hu ro bg hr sl el uk".split(separator: " ").map(String.init))
        XCTAssertEqual(Set(AppLanguage.allCases.map(\.rawValue)), suite)
        for code in suite {
            guard let path = Bundle.main.path(forResource: code, ofType: "lproj"),
                  let bundle = Bundle(path: path) else {
                XCTFail("Missing packaged locale: " + code)
                continue
            }
            XCTAssertNotEqual(bundle.localizedString(forKey: "Continue", value: "__MISSING__", table: nil), "__MISSING__", code)
        }
    }
}
