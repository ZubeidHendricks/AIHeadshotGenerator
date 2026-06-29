import XCTest
import UIKit
// HeadshotService.swift compiled into this test target.

final class HeadshotTests: XCTestCase {
    private func image(_ s: CGFloat = 400) -> UIImage {
        let f = UIGraphicsImageRendererFormat.default(); f.scale = 1
        return UIGraphicsImageRenderer(size: CGSize(width: s, height: s), format: f).image { c in
            UIColor.systemPink.setFill(); c.fill(CGRect(x: 0, y: 0, width: s, height: s))
        }
    }

    func testStyleCatalog() {
        XCTAssertGreaterThanOrEqual(HeadshotStyle.all.count, 2)
        XCTAssertFalse(HeadshotStyle.all[0].isPremium)
    }

    // On a synthetic non-person image the pipeline should either produce an image
    // or report .noPerson — never crash.
    func testGenerateRunsGracefully() async {
        do {
            let out = try await OnDeviceHeadshotService().generate(from: image(), style: HeadshotStyle.all[0])
            XCTAssertNotNil(out.cgImage)
        } catch HeadshotError.noPerson {
            // acceptable for a synthetic image with no person
        } catch {
            XCTFail("unexpected error: \(error)")
        }
    }
}
