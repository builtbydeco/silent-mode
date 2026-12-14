import SwiftUI
import XCTest

/// Draws the notch pill off screen (no window) so its shape and layout can be
/// looked at. Pictures land in the temporary folder as silentmode-hud-*.png.
final class NotchHUDRenderTests: XCTestCase {
    @MainActor
    func testRendersBothStates() throws {
        for (name, silent, expanded, pressed) in [("on", true, true, false), ("off", false, true, false), ("pressed", false, true, true), ("closed", true, false, false)] {
            let model = NotchHUDModel()
            model.silent = silent
            model.expanded = expanded
            model.pressed = pressed
            let view = NotchHUDView(model: model, height: 32)
                .frame(width: 420, height: 48)
                .background(Color(red: 0.35, green: 0.25, blue: 0.15))
            let renderer = ImageRenderer(content: view)
            renderer.scale = 4
            let image = try XCTUnwrap(renderer.nsImage)
            let rep = try XCTUnwrap(NSBitmapImageRep(data: try XCTUnwrap(image.tiffRepresentation)))
            let png = try XCTUnwrap(rep.representation(using: .png, properties: [:]))
            let url = URL(fileURLWithPath: "/tmp/silentmode-hud-\(name).png")
            try png.write(to: url)
            XCTAssertGreaterThan(png.count, 1000)
        }
    }
}

/// The words must sit beside the camera housing, never under it.
final class NotchHUDFitTests: XCTestCase {
    func testLeftSideFitsBesideTheNotch() {
        let notchWidth: CGFloat = 185 // a 14-inch MacBook Pro notch, in points
        let visibleSide = (NotchMetrics.openWidth - notchWidth) / 2
        let font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        let label = ("Silent" as NSString).size(withAttributes: [.font: font]).width
        let left = NotchMetrics.sidePadding + BellButton.size + 8 + label
        XCTAssertLessThanOrEqual(left, visibleSide - 4, "label runs under the notch")
        let value = ("Off" as NSString).size(withAttributes: [.font: font]).width
        XCTAssertLessThanOrEqual(NotchMetrics.sidePadding + value, visibleSide - 4)
    }
}
