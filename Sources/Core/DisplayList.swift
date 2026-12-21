// メニューに並べるディスプレイ一覧の組み立てと、OFF にしてよいかの判定。
// AppKit / CoreGraphics に依存させず、単体でテストできるようにしている。

struct DisplayEntry: Equatable {
    let id: UInt32
    let name: String
    let isEnabled: Bool
}

/// - Parameters:
///   - online: 接続中として OS が返すディスプレイ（OS の順）
///   - active: いま表示に使われているディスプレイ
///   - names: いま取得できた名前
///   - remembered: このアプリが OFF にして覚えているディスプレイ（ID → 名前）
func buildDisplayList(
    online: [UInt32],
    active: Set<UInt32>,
    names: [UInt32: String],
    remembered: [UInt32: String]
) -> [DisplayEntry] {
    // OFF にしたディスプレイが online から消えても、ON に戻せるよう一覧に残す
    let onlineSet = Set(online)
    let ids = online + remembered.keys.filter { !onlineSet.contains($0) }.sorted()
    return ids.map { id in
        DisplayEntry(
            id: id,
            name: names[id] ?? remembered[id] ?? "ディスプレイ \(id)",
            isEnabled: active.contains(id)
        )
    }
}

/// 有効なディスプレイが 1 台だけのときに切ると画面が真っ暗になるので、2 台以上あるときだけ許す
func canTurnOff(_ id: UInt32, in entries: [DisplayEntry]) -> Bool {
    guard entries.contains(where: { $0.id == id && $0.isEnabled }) else { return false }
    return entries.filter(\.isEnabled).count >= 2
}
