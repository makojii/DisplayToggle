import AppKit
import ServiceManagement

/// メニューバーのアイコンと、ディスプレイごとのトグルスイッチを並べたメニュー
@MainActor
final class StatusMenu: NSObject, NSMenuDelegate {
    private let controller: DisplayController
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let menu = NSMenu()

    init(controller: DisplayController) {
        self.controller = controller
        super.init()
        statusItem.button?.image = NSImage(
            systemSymbolName: "display.2",
            accessibilityDescription: "DisplayToggle"
        )
        menu.delegate = self
        statusItem.menu = menu
        rebuild()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        rebuild()
    }

    private func rebuild() {
        menu.removeAllItems()

        let entries = controller.entries()
        for entry in entries {
            let item = NSMenuItem()
            // OFF のものはいつでも ON にできる。ON のものは最後の 1 台なら切れない
            let isToggleable = entry.isEnabled ? canTurnOff(entry.id, in: entries) : true
            item.view = makeRow(for: entry, isToggleable: isToggleable)
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let loginItem = NSMenuItem(
            title: "ログイン時に起動",
            action: #selector(handleToggleLoginItem),
            keyEquivalent: ""
        )
        loginItem.target = self
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(loginItem)

        menu.addItem(NSMenuItem(
            title: "終了",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))
    }

    func makeRow(for entry: DisplayEntry, isToggleable: Bool) -> NSView {
        let row = NSView(frame: NSRect(x: 0, y: 0, width: 280, height: 32))

        let label = NSTextField(labelWithString: entry.name)
        label.textColor = entry.isEnabled ? .labelColor : .secondaryLabelColor
        label.lineBreakMode = .byTruncatingTail
        label.translatesAutoresizingMaskIntoConstraints = false

        let toggle = NSSwitch()
        toggle.controlSize = .small
        toggle.state = entry.isEnabled ? .on : .off
        toggle.isEnabled = isToggleable
        toggle.tag = Int(entry.id)
        toggle.target = self
        toggle.action = #selector(handleSwitch(_:))
        toggle.translatesAutoresizingMaskIntoConstraints = false
        if !isToggleable {
            row.toolTip = "最後の 1 台は OFF にできません"
        }

        row.addSubview(label)
        row.addSubview(toggle)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: 14),
            label.centerYAnchor.constraint(equalTo: row.centerYAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: toggle.leadingAnchor, constant: -12),
            toggle.trailingAnchor.constraint(equalTo: row.trailingAnchor, constant: -14),
            toggle.centerYAnchor.constraint(equalTo: row.centerYAnchor),
        ])
        return row
    }

    @objc private func handleSwitch(_ sender: NSSwitch) {
        let isSucceeded = controller.setEnabled(sender.state == .on, id: UInt32(sender.tag))
        if !isSucceeded {
            NSSound.beep()
        }
        // 押されたスイッチ自身を含む行を作り直すので、アクションを抜けてから行う
        DispatchQueue.main.async { [weak self] in
            self?.rebuild()
        }
    }

    @objc private func handleToggleLoginItem() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "ログイン項目を変更できませんでした"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }
}
