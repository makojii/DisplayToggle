// Core の判定ロジックのテスト。scripts/test.sh で Sources/Core と一緒にビルドして実行する。
import Foundation

var failures = 0

func check(_ condition: Bool, _ name: String) {
    if condition {
        print("PASS \(name)")
    } else {
        print("FAIL \(name)")
        failures += 1
    }
}

func testOrderAndRememberedAppended() {
    let list = buildDisplayList(
        online: [4, 3],
        active: [4],
        names: [4: "VG27AQL1A"],
        remembered: [9: "古いモニタ", 3: "LG ULTRAFINE", 7: "別のモニタ"]
    )
    check(list.map(\.id) == [4, 3, 7, 9], "testOrderAndRememberedAppended: 並び")
    check(list.map(\.isEnabled) == [true, false, false, false], "testOrderAndRememberedAppended: 有効状態")
}

func testNameFallback() {
    let list = buildDisplayList(
        online: [1, 2, 3],
        active: [1, 2, 3],
        names: [1: "A"],
        remembered: [1: "古いA", 2: "B"]
    )
    check(list.map(\.name) == ["A", "B", "ディスプレイ 3"], "testNameFallback")
}

func testCanTurnOffLastEnabled() {
    let entries = [
        DisplayEntry(id: 1, name: "A", isEnabled: true),
        DisplayEntry(id: 2, name: "B", isEnabled: false),
    ]
    check(canTurnOff(1, in: entries) == false, "testCanTurnOffLastEnabled")
}

func testCanTurnOffWithTwo() {
    let entries = [
        DisplayEntry(id: 1, name: "A", isEnabled: true),
        DisplayEntry(id: 2, name: "B", isEnabled: true),
    ]
    check(canTurnOff(1, in: entries) == true, "testCanTurnOffWithTwo")
}

func testCanTurnOffAlreadyDisabled() {
    let entries = [
        DisplayEntry(id: 1, name: "A", isEnabled: true),
        DisplayEntry(id: 2, name: "B", isEnabled: true),
        DisplayEntry(id: 3, name: "C", isEnabled: false),
    ]
    check(canTurnOff(3, in: entries) == false, "testCanTurnOffAlreadyDisabled")
}

testOrderAndRememberedAppended()
testNameFallback()
testCanTurnOffLastEnabled()
testCanTurnOffWithTwo()
testCanTurnOffAlreadyDisabled()

if failures > 0 {
    print("\(failures) 件失敗")
    exit(1)
}
print("すべて成功")
