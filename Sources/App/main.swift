import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let controller: DisplayController
    private var statusMenu: StatusMenu?

    init(controller: DisplayController) {
        self.controller = controller
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusMenu = StatusMenu(controller: controller)
    }

    func applicationWillTerminate(_ notification: Notification) {
        // 終了後に OFF のまま取り残さない
        controller.restoreAll()
    }
}

/// 動作確認用の CLI モード: DisplayToggle --list / --off <id> / --on <id>
/// 該当する引数がなければ nil を返し、常駐アプリとして起動する
@MainActor
func runCommandLine(_ arguments: [String], controller: DisplayController) -> Int32? {
    switch arguments.first {
    case "--list":
        for entry in controller.entries() {
            print("\(entry.id)\t\(entry.isEnabled ? "ON " : "OFF")\t\(entry.name)")
        }
        return 0
    case "--off", "--on":
        guard arguments.count >= 2, let id = UInt32(arguments[1]) else {
            print("使い方: DisplayToggle \(arguments[0]) <id>")
            return 2
        }
        let enabling = arguments[0] == "--on"
        if !enabling && !canTurnOff(id, in: controller.entries()) {
            print("OFF にできません（有効なディスプレイが 1 台だけか、既に OFF です）")
            return 1
        }
        return controller.setEnabled(enabling, id: id) ? 0 : 1
    default:
        return nil
    }
}

// main.swift のトップレベルはメインスレッドで動くので、その前提で AppKit を扱う
MainActor.assumeIsolated {
    let controller = DisplayController()
    if let code = runCommandLine(Array(CommandLine.arguments.dropFirst()), controller: controller) {
        exit(code)
    }

    let app = NSApplication.shared
    let delegate = AppDelegate(controller: controller)
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
