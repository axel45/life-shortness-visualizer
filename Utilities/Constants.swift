import Foundation

enum Constants {
    static let weeksPerYear: Int = 52
    static let defaultLifeExpectancy: Int = 80
    static let maxCategories: Int = 5
    static let maxCategoryNameLength: Int = 20
    static let maxLifeStageName: Int = 20
}

/// グリッドの丸の大きさを画面幅から決める。
/// 列数は常に52（1年＝52週）。幅に52列がぴったり収まるようにセル（丸＋間隔）の大きさを計算する。
enum GridLayout {
    static let columns: Int = Constants.weeksPerYear

    /// 幅 width に52列を収めるときのセルの大きさ（丸＋間隔）
    static func cellSize(forWidth width: CGFloat) -> CGFloat {
        max(1, width / CGFloat(columns))
    }

    /// 壁紙のグリッドの上端（ロック画面の時計の下）。設計値 390×844 で y=211 を画面高の比率にしたもの
    static let wallpaperGridTopRatio: CGFloat = 211.0 / 844.0

    static func wallpaperGridTop(forHeight height: CGFloat) -> CGFloat {
        height * wallpaperGridTopRatio
    }
}

/// v2で対応する機能の表示フラグ（2026-11-15 決定）。
/// false の間は画面から隠し、遷移もしない。DB構造・モデル・ロジックは残しているので true に戻せば復活する。
enum FeatureFlags {
    /// 統計タブ（StatsSheet）
    static let statsEnabled: Bool = false
    /// 壁紙設定ガイド（オンボーディング O03・設定画面の「壁紙設定ガイドを見る」）
    static let wallpaperGuideEnabled: Bool = false
}
