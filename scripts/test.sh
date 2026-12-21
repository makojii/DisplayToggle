#!/bin/bash
# Core のテストをビルドして実行する（Xcode なしで動くよう swiftc を直接使う）
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
# トップレベルのコードは main.swift にしか書けないので、テストをその名前でコピーして使う
cp Tests/CoreTests.swift build/main.swift
swiftc -o build/core-tests Sources/Core/*.swift build/main.swift
./build/core-tests
