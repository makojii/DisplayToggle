import AppKit
import CoreGraphics

// BetterDisplay などと同じく、CoreGraphics の非公開 API でディスプレイの接続を切り替える。
// 公開されていない関数なので、OS の更新で使えなくなる可能性がある。
@_silgen_name("CGSConfigureDisplayEnabled")
private func CGSConfigureDisplayEnabled(
    _ config: CGDisplayConfigRef?,
    _ display: CGDirectDisplayID,
    _ enabled: Bool
) -> CGError

@MainActor
final class DisplayController {
    private let defaults = UserDefaults.standard
    private let rememberedKey = "disabledDisplays"

    /// このアプリが OFF にしたディスプレイ（ID → 名前）。OFF 中は名前が取れなくなるので覚えておく
    private var remembered: [UInt32: String] {
        get {
            let stored = defaults.dictionary(forKey: rememberedKey) as? [String: String] ?? [:]
            return stored.reduce(into: [:]) { result, pair in
                if let id = UInt32(pair.key) { result[id] = pair.value }
            }
        }
        set {
            let stored = Dictionary(uniqueKeysWithValues: newValue.map { (String($0.key), $0.value) })
            defaults.set(stored, forKey: rememberedKey)
        }
    }

    func entries() -> [DisplayEntry] {
        let online = Self.displayIDs(CGGetOnlineDisplayList)
        let active = Set(Self.displayIDs(CGGetActiveDisplayList))
        // 再ログインなどで既に表示に戻っているものは、覚えておく必要がない
        let stale = remembered.keys.filter { active.contains($0) }
        if !stale.isEmpty {
            var current = remembered
            stale.forEach { current[$0] = nil }
            remembered = current
        }
        return buildDisplayList(
            online: online,
            active: active,
            names: Self.currentNames(),
            remembered: remembered
        )
    }

    @discardableResult
    func setEnabled(_ enabled: Bool, id: UInt32) -> Bool {
        let name = entries().first { $0.id == id }?.name

        var config: CGDisplayConfigRef?
        guard CGBeginDisplayConfiguration(&config) == .success else { return false }
        guard CGSConfigureDisplayEnabled(config, id, enabled) == .success else {
            CGCancelDisplayConfiguration(config)
            forgetIfUnplugged(id, enabling: enabled)
            return false
        }
        // forSession: ログアウト・再起動で元に戻る（設定を恒久的に書き換えない）
        guard CGCompleteDisplayConfiguration(config, .forSession) == .success else {
            forgetIfUnplugged(id, enabling: enabled)
            return false
        }

        var current = remembered
        current[id] = enabled ? nil : name
        remembered = current
        return true
    }

    func restoreAll() {
        for id in remembered.keys.sorted() {
            setEnabled(true, id: id)
        }
    }

    /// ON に戻せなかったディスプレイが物理的に外されていたら、一覧に残し続けないよう忘れる
    private func forgetIfUnplugged(_ id: UInt32, enabling: Bool) {
        guard enabling, !Self.displayIDs(CGGetOnlineDisplayList).contains(id) else { return }
        var current = remembered
        current[id] = nil
        remembered = current
    }

    private static func displayIDs(
        _ query: (UInt32, UnsafeMutablePointer<CGDirectDisplayID>?, UnsafeMutablePointer<UInt32>?) -> CGError
    ) -> [UInt32] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard query(UInt32(ids.count), &ids, &count) == .success else { return [] }
        return Array(ids.prefix(Int(count)))
    }

    private static func currentNames() -> [UInt32: String] {
        NSScreen.screens.reduce(into: [:]) { result, screen in
            let key = NSDeviceDescriptionKey("NSScreenNumber")
            if let id = (screen.deviceDescription[key] as? NSNumber)?.uint32Value {
                result[id] = screen.localizedName
            }
        }
    }
}
