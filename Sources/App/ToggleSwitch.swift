import AppKit

/// ON のときにアクセントカラーで塗るトグルスイッチ。
/// NSSwitch はメニューの中だと（メニューのウィンドウがアクティブにならないため）非アクティブ表示になり、
/// ON でも灰色のままになる。そのため自前で描く。
final class ToggleSwitch: NSControl {
    var isOn = false {
        didSet { needsDisplay = true }
    }

    override var isEnabled: Bool {
        didSet { needsDisplay = true }
    }

    override var intrinsicContentSize: NSSize {
        NSSize(width: 36, height: 20)
    }

    override func draw(_ dirtyRect: NSRect) {
        NSGraphicsContext.current?.cgContext.setAlpha(isEnabled ? 1 : 0.4)

        let radius = bounds.height / 2
        let track = NSBezierPath(roundedRect: bounds, xRadius: radius, yRadius: radius)
        (isOn ? NSColor.controlAccentColor : NSColor.tertiaryLabelColor).setFill()
        track.fill()

        let inset: CGFloat = 2
        let knobSize = bounds.height - inset * 2
        let knobX = isOn ? bounds.maxX - inset - knobSize : bounds.minX + inset
        let knob = NSBezierPath(ovalIn: NSRect(x: knobX, y: inset, width: knobSize, height: knobSize))

        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowColor = NSColor.black.withAlphaComponent(0.3)
        shadow.shadowOffset = NSSize(width: 0, height: -0.5)
        shadow.shadowBlurRadius = 1
        shadow.set()
        NSColor.white.setFill()
        knob.fill()
        NSGraphicsContext.restoreGraphicsState()
    }

    // メニュー内のビューには mouseUp が届くので、押して離したときに切り替える
    override func mouseDown(with event: NSEvent) {}

    override func mouseUp(with event: NSEvent) {
        guard isEnabled, bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        toggle()
    }

    private func toggle() {
        isOn.toggle()
        sendAction(action, to: target)
    }

    // VoiceOver からも ON/OFF を読めて操作できるようにする
    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .checkBox }
    override func accessibilityValue() -> Any? { isOn ? 1 : 0 }
    override func accessibilityPerformPress() -> Bool {
        guard isEnabled else { return false }
        toggle()
        return true
    }
}
