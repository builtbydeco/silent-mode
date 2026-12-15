import AppKit
import SwiftUI

// The notch pill shown when the Control Center control is clicked. Sizes and
// timing were measured from a recording of Alcove's volume pill:
// 368 pt wide at notch height, opens in about a quarter second with its
// contents blurring in, holds about 1.5 s. It is a separate overlay drawn on
// top of the notch; Alcove itself is not touched.

enum NotchMetrics {
    static let openWidth: CGFloat = 368
    static let closedWidth: CGFloat = 200
    static let ear: CGFloat = 6          // the small outward curve at the top corners
    static let bottomRadius: CGFloat = 10
    static let sidePadding: CGFloat = 12
    static let hold: TimeInterval = 1.5
    static let open = Animation.spring(response: 0.24, dampingFraction: 0.86)
    static let close = Animation.spring(response: 0.28, dampingFraction: 1)
}

/// The notch outline: flush with the top of the screen, flaring out at the
/// top corners and rounded at the bottom.
struct NotchShape: Shape {
    var ear = NotchMetrics.ear
    var radius = NotchMetrics.bottomRadius

    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addQuadCurve(to: CGPoint(x: rect.minX + ear, y: rect.minY + ear),
                       control: CGPoint(x: rect.minX + ear, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.minX + ear, y: rect.maxY - radius))
        p.addQuadCurve(to: CGPoint(x: rect.minX + ear + radius, y: rect.maxY),
                       control: CGPoint(x: rect.minX + ear, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX - ear - radius, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - ear, y: rect.maxY - radius),
                       control: CGPoint(x: rect.maxX - ear, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.maxX - ear, y: rect.minY + ear))
        p.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY),
                       control: CGPoint(x: rect.maxX - ear, y: rect.minY))
        p.closeSubpath()
        return p
    }
}

@Observable
final class NotchHUDModel {
    var expanded = false
    var silent = false
    /// True for a moment while the bell pops, as if pressed.
    var pressed = false
    /// Goes up by one each time silent mode is switched off, to ring the bell.
    var rings = 0
}

/// The bell, moving the way the iPhone's silent switch does: a small pop,
/// then either the slash is drawn across a red bell (on) or a white bell
/// rings (off). No plate or outline behind it. All motion is Apple's own SF
/// Symbol effects plus a scale.
struct BellButton: View {
    var model: NotchHUDModel
    static let size: CGFloat = 18
    static let red = Color(red: 1, green: 0.27, blue: 0.23)

    var body: some View {
        Image(systemName: model.silent ? "bell.slash.fill" : "bell.fill")
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(model.silent ? Self.red : .white)
            .contentTransition(.symbolEffect(.replace.magic(fallback: .replace)))
            .symbolEffect(.wiggle.byLayer, options: .nonRepeating, value: model.rings)
            .frame(width: Self.size, height: Self.size)
            .scaleEffect(model.pressed ? 1.2 : 1)
    }
}

struct NotchHUDView: View {
    var model: NotchHUDModel
    var height: CGFloat

    var body: some View {
        let width = model.expanded ? NotchMetrics.openWidth : NotchMetrics.closedWidth
        HStack(spacing: 8) {
            BellButton(model: model)
            // "Silent", not "Silent Mode": the camera housing hides the middle
            // 185 pt of the pill, leaving about 91 pt each side.
            Text("Silent")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .fixedSize()
            Spacer(minLength: 0)
            Text(model.silent ? "On" : "Off")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white.opacity(0.8))
                .contentTransition(.numericText())
        }
        .padding(.horizontal, NotchMetrics.sidePadding + NotchMetrics.ear)
        .frame(width: NotchMetrics.openWidth + 2 * NotchMetrics.ear, height: height)
        .opacity(model.expanded ? 1 : 0)
        .blur(radius: model.expanded ? 0 : 8)
        .scaleEffect(x: model.expanded ? 1 : 0.6, anchor: .center)
        .frame(width: width + 2 * NotchMetrics.ear, height: height)
        .background(NotchShape().fill(.black))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

/// Owns the overlay window. Shows nothing on a Mac with no notch.
final class NotchHUD {
    private var panel: NSPanel?
    private let model = NotchHUDModel()
    private var closeWork: DispatchWorkItem?
    private let topSpace = TopSpace()

    /// `was` is the state before the click, so the bell is seen flipping.
    func show(was: Bool, now: Bool) {
        guard let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) else { return }
        let height = screen.safeAreaInsets.top
        let size = CGSize(width: NotchMetrics.openWidth + 40, height: height)
        let frame = CGRect(x: screen.frame.midX - size.width / 2, y: screen.frame.maxY - size.height,
                           width: size.width, height: size.height)

        if panel == nil {
            let p = NSPanel(contentRect: frame, styleMask: [.borderless, .nonactivatingPanel],
                            backing: .buffered, defer: false)
            p.isOpaque = false
            p.backgroundColor = .clear
            p.hasShadow = false
            p.ignoresMouseEvents = true
            p.isReleasedWhenClosed = false
            p.hidesOnDeactivate = false
            p.level = NSWindow.Level(rawValue: 2_147_483_630)
            p.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            p.contentView = NSHostingView(rootView: NotchHUDView(model: model, height: height))
            panel = p
        }
        panel?.setFrame(frame, display: true)

        closeWork?.cancel()
        if !model.expanded { model.silent = was }
        panel?.orderFrontRegardless()
        if let panel { topSpace.lift(panel, level: 400) }

        DispatchQueue.main.async { [self] in
            withAnimation(NotchMetrics.open) { model.expanded = true }
            guard was != now else { return }
            // Press: the bell pops. Then it changes. Then it settles.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [self] in
                withAnimation(.spring(response: 0.22, dampingFraction: 0.6)) { model.pressed = true }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.30) { [self] in
                withAnimation(.snappy(duration: 0.3)) { model.silent = now }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { [self] in
                withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { model.pressed = false }
                if !now { model.rings += 1 }
            }
        }

        let work = DispatchWorkItem { [self] in
            withAnimation(NotchMetrics.close) { model.expanded = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [self] in
                if !model.expanded { panel?.orderOut(nil) }
            }
        }
        closeWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.42 + NotchMetrics.hold, execute: work)
    }
}
