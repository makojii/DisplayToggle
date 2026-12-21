# DisplayToggle Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** メニューバーのトグルスイッチで、ディスプレイごとに接続を ON/OFF できる常駐アプリを作る。

**Architecture:** 判定ロジック（一覧の合成、OFF にしてよいか）は AppKit に依存しない `Sources/Core` に置き、`swiftc` で直接ビルドするテスト実行ファイルで確かめる。CoreGraphics の非公開 API 呼び出しとメニュー UI は `Sources/App` に置く。

**Tech Stack:** Swift 6.4（Command Line Tools のみ、Xcode なし）、AppKit、CoreGraphics、ServiceManagement

**Spec:** `docs/design.md`

## Global Constraints

- Xcode プロジェクト・SwiftPM を使わない（CLT では Swift Testing がビルドできないため）。`swiftc` + シェルスクリプト
- `Info.plist` に `LSUIElement = true`（Dock に出さない）
- 有効なディスプレイが 1 台のとき、そのスイッチは切れない
- 終了時に OFF のディスプレイをすべて ON に戻す
- OFF にしたディスプレイは UserDefaults キー `disabledDisplays`（`[String: String]`、ID → 名前）に保存する

## Review Focus

1. OFF にしたディスプレイが `CGGetOnlineDisplayList` から消える場合 → 保存した ID と名前で一覧に残り、ON に戻せる
2. 保存してあるが物理的に外されたディスプレイ → ON にしようとして失敗したら保存から消す
3. アプリが落ちたあとの再起動 → 保存分が OFF 状態で一覧に出る
4. 2 台とも OFF にしようとする → 2 台目のスイッチは無効表示
5. 名前が取れないディスプレイ → `ディスプレイ <ID>` と表示

---

### Task 1: 一覧の合成と OFF 可否の判定（Core）

**Files:**
- Create: `Sources/Core/DisplayList.swift`
- Test: `Tests/CoreTests.swift`, `scripts/test.sh`

**Interfaces:**
- Produces:
  - `struct DisplayEntry: Equatable { let id: UInt32; let name: String; let isEnabled: Bool }`
  - `func buildDisplayList(online: [UInt32], active: Set<UInt32>, names: [UInt32: String], remembered: [UInt32: String]) -> [DisplayEntry]`
    - online の順に並べ、remembered にあって online に無いものを ID 順で後ろに足す
    - 名前は names → remembered → `ディスプレイ <ID>` の順
    - isEnabled は active に含まれるか
  - `func canTurnOff(_ id: UInt32, in entries: [DisplayEntry]) -> Bool` … 対象が有効で、有効な台数が 2 以上

- [ ] テスト: `testOrderAndRememberedAppended`, `testNameFallback`, `testCanTurnOffLastEnabled`(false), `testCanTurnOffWithTwo`(true), `testCanTurnOffAlreadyDisabled`(false)
- [ ] `scripts/test.sh` で失敗を確認 → 実装 → 成功を確認

### Task 2: ディスプレイ制御（App）

**Files:**
- Create: `Sources/App/DisplayController.swift`

**Interfaces:**
- Consumes: Task 1 の `buildDisplayList`, `canTurnOff`
- Produces:
  - `final class DisplayController`
    - `func entries() -> [DisplayEntry]`
    - `func setEnabled(_ enabled: Bool, id: UInt32) -> Bool`（成功で true。OFF 成功で remembered に追加、ON 成功または ON 失敗で remembered から削除）
    - `func restoreAll()`
- 非公開 API: `@_silgen_name("CGSConfigureDisplayEnabled") func CGSConfigureDisplayEnabled(_ config: CGDisplayConfigRef?, _ display: CGDirectDisplayID, _ enabled: Bool) -> CGError`
  - `CGBeginDisplayConfiguration` → 呼び出し → `CGCompleteDisplayConfiguration(config, .forSession)`、失敗時は `CGCancelDisplayConfiguration`

### Task 3: メニューバー UI と CLI モード

**Files:**
- Create: `Sources/App/StatusMenu.swift`, `Sources/App/main.swift`, `Resources/Info.plist`, `scripts/build.sh`

- `StatusMenu`: `NSStatusItem`（SF Symbol `display.2`）。`menuNeedsUpdate` で行を作り直す。各行は「名前ラベル＋`NSSwitch`」のカスタムビュー。`canTurnOff` が false の有効行はスイッチを無効化。下に「ログイン時に起動」（`SMAppService.mainApp`）と「終了」
- `main.swift`: 引数 `--list` / `--off <id>` / `--on <id>` なら CLI として実行して終了。それ以外は常駐。`applicationWillTerminate` で `restoreAll()`
- `build.sh`: `build/DisplayToggle.app` を組み立て、ad-hoc 署名
- [ ] `scripts/build.sh` が通る
- [ ] CLI で LG ULTRAFINE を `--off` → `--list` で消えたことを確認 → `--on` で戻ることを確認
- [ ] 常駐起動してメニューのトグル表示を確認
