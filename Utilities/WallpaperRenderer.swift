import SwiftUI
import Photos

@MainActor
enum WallpaperRenderer {

    static func generateAndSave(
        profile: UserProfile,
        weekRecords: [WeekRecord],
        screenSize: CGSize,
        scale: CGFloat = UIScreen.main.scale
    ) async throws {
        let wallpaperView = WallpaperGridView(
            profile: profile,
            weekRecords: weekRecords,
            screenSize: screenSize
        )

        let renderer = ImageRenderer(content: wallpaperView.frame(width: screenSize.width, height: screenSize.height))
        renderer.scale = scale
        renderer.proposedSize = .init(width: screenSize.width, height: screenSize.height)

        guard let image = renderer.uiImage else {
            throw WallpaperError.renderFailed
        }

        guard let data = image.pngData() else { throw WallpaperError.renderFailed }
        try await saveToPhotoLibrary(imageData: data)

        UserDefaults.standard.set(Date(), forKey: UserDefaultsKey.lastWallpaperGeneratedAt)
    }

    private nonisolated static func saveToPhotoLibrary(imageData: Data) async throws {
        let status = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard status == .authorized || status == .limited else {
            throw WallpaperError.photoPermissionDenied
        }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            PHPhotoLibrary.shared().performChanges {
                let request = PHAssetCreationRequest.forAsset()
                request.addResource(with: .photo, data: imageData, options: nil)
            } completionHandler: { success, error in
                if let error { continuation.resume(throwing: error) }
                else { continuation.resume() }
            }
        }
    }
}

enum WallpaperError: LocalizedError {
    case renderFailed
    case photoPermissionDenied

    var errorDescription: String? {
        switch self {
        case .renderFailed:
            return "壁紙の生成に失敗しました"
        case .photoPermissionDenied:
            return "写真ライブラリへのアクセスが許可されていません"
        }
    }
}

struct WallpaperGridView: View {
    let profile: UserProfile
    let weekRecords: [WeekRecord]
    let screenSize: CGSize

    private let columns = GridLayout.columns
    /// 左右の余白（片側）。52列をこの内側に収める
    private let horizontalMargin: CGFloat = 16
    /// セル（丸＋間隔）に対する丸の比率。従来の 6.5pt:2pt と同じ見た目の比率
    private let dotRatio: CGFloat = 6.5 / 8.5

    private var cellSize: CGFloat { GridLayout.cellSize(forWidth: screenSize.width - horizontalMargin * 2) }
    /// グリッドの上端。ロック画面の時計の下から始める（設計値 390×844 で y=211 → 画面高の25%）
    private var gridTop: CGFloat { GridLayout.wallpaperGridTop(forHeight: screenSize.height) }
    private var gridHeight: CGFloat { CGFloat(profile.lifeExpectancy) * cellSize }
    private var dotSize: CGFloat { cellSize * dotRatio }
    private var dotSpacing: CGFloat { cellSize - dotSize }

    private var weekRecordMap: [Int: WeekRecord] {
        Dictionary(uniqueKeysWithValues: weekRecords.map { ($0.lifeWeekIndex, $0) })
    }

    var body: some View {
        ZStack(alignment: .top) {
            Color.black

            DotGridCanvas(
                rows: profile.lifeExpectancy,
                columns: columns,
                dotSize: dotSize,
                dotSpacing: dotSpacing,
                currentLifeWeekIndex: WeekCalculator.lifeWeekIndex(from: profile.birthDate),
                selectedLifeWeekIndex: nil,
                weekRecordMap: weekRecordMap,
                centeredLayout: true,   // 横方向の中央寄せ（縦は frame の高さ＝グリッド高なのでずれない）
                onTap: nil
            )
            .frame(width: screenSize.width, height: gridHeight)
            .offset(y: gridTop)
        }
    }
}
