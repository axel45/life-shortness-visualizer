import Testing
import Foundation

// GridLayout をインライン定義（テスト用スタンドアロン）。本体は Utilities/Constants.swift
private enum Layout {
    static let columns = 52
    static func cellSize(forWidth width: Double) -> Double { max(1, width / Double(columns)) }
    static func wallpaperGridTop(forHeight height: Double) -> Double { height * 211.0 / 844.0 }
}

/// 端末ごとの画面サイズ（pt）とセーフエリア。iPhone SE は対象外（2026-11-15 決定）
private struct Device {
    let name: String
    let width: Double, height: Double, safeTop: Double, safeBottom: Double
}

private let devices: [Device] = [
    .init(name: "iPhone 13 mini", width: 375, height: 812, safeTop: 50, safeBottom: 34),
    .init(name: "iPhone 12/13/14", width: 390, height: 844, safeTop: 47, safeBottom: 34),
    .init(name: "iPhone 15/16", width: 393, height: 852, safeTop: 59, safeBottom: 34),
    .init(name: "iPhone 16 Pro / 17", width: 402, height: 874, safeTop: 62, safeBottom: 34),
    .init(name: "iPhone Air", width: 420, height: 912, safeTop: 68, safeBottom: 34),
    .init(name: "iPhone 16 Plus", width: 430, height: 932, safeTop: 59, safeBottom: 34),
    .init(name: "iPhone 16/17 Pro Max", width: 440, height: 956, safeTop: 62, safeBottom: 34),
]

private let rows = 80
private let tabBarHeight = 49.0
private let dateLabelHeight = 21.0     // caption2 + 上下 padding 4pt
private let gridHorizontalPadding = 8.0 // GridView の .padding(.horizontal, 8)
private let wallpaperMargin = 16.0      // WallpaperGridView の左右余白（片側）

@Suite("GridLayout")
struct GridLayoutTests {

    @Test("メイン画面：52列が画面幅に収まる", arguments: devices.map(\.name))
    func appColumnsFit(name: String) {
        let d = devices.first { $0.name == name }!
        let width = d.width - gridHorizontalPadding * 2
        let cell = Layout.cellSize(forWidth: width)
        #expect(Double(Layout.columns) * cell <= width + 0.001)
    }

    @Test("メイン画面：80行がタブバーより上に収まる", arguments: devices.map(\.name))
    func appRowsFit(name: String) {
        let d = devices.first { $0.name == name }!
        let cell = Layout.cellSize(forWidth: d.width - gridHorizontalPadding * 2)
        let available = d.height - d.safeTop - d.safeBottom - tabBarHeight - dateLabelHeight
        #expect(Double(rows) * cell <= available)
    }

    @Test("壁紙：52列が左右余白の内側に、80行が画面内に収まる", arguments: devices.map(\.name))
    func wallpaperFits(name: String) {
        let d = devices.first { $0.name == name }!
        let width = d.width - wallpaperMargin * 2
        let cell = Layout.cellSize(forWidth: width)
        #expect(Double(Layout.columns) * cell <= width + 0.001)
        #expect(Double(rows) * cell <= d.height)
    }

    @Test("メイン画面：グリッドが上下中央、日付表示が1行目の真上に収まる", arguments: devices.map(\.name))
    func appCentered(name: String) {
        let d = devices.first { $0.name == name }!
        let cell = Layout.cellSize(forWidth: d.width - gridHorizontalPadding * 2)
        // ステータスバーの下からタブバーの上まで（日付表示もこの中に置く）
        let area = d.height - d.safeTop - d.safeBottom - tabBarHeight
        let gridHeight = Double(rows) * cell
        let gridTop = (area - gridHeight) / 2
        #expect(gridTop - dateLabelHeight >= 0)          // 日付表示が画面上端からはみ出さない
        #expect(gridTop + gridHeight <= area)            // 全行がタブバーより上
    }

    @Test("壁紙：時計の下から始めて、80行・85行ともホームインジケーターより上に収まる", arguments: devices.map(\.name))
    func wallpaperBelowClock(name: String) {
        let d = devices.first { $0.name == name }!
        let cell = Layout.cellSize(forWidth: d.width - wallpaperMargin * 2)
        let top = Layout.wallpaperGridTop(forHeight: d.height)
        for r in [80, 85] {
            #expect(top + Double(r) * cell <= d.height - d.safeBottom)
        }
    }
}
