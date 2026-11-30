import SwiftUI

extension ArtworkDetailPalette {
    var colorScheme: ColorScheme {
        prefersDarkAppearance ? .dark : .light
    }

    var backgroundColor: Color {
        Color(
            red: backgroundRGB.x,
            green: backgroundRGB.y,
            blue: backgroundRGB.z
        )
    }

    /// 让详情页明暗跟随系统 / App 外观，封面只贡献色调。
    ///
    /// 原先明暗完全由封面平均亮度决定（`ArtworkAccentColorProvider.makeDetailPalette`
    /// 里的 `prefersDarkAppearance = luminance < 0.52`），深色模式下遇到亮色封面就会把
    /// 整页连同 TabBar / dock 一起刷成浅色。这里把已有底色按同一套混合系数反解回
    /// 封面主色，再按目标外观重新混一次，得到「同色调、但明暗正确」的底色。
    func resolved(for appearance: ColorScheme) -> ArtworkDetailPalette {
        let wantsDarkAppearance = appearance == .dark
        guard wantsDarkAppearance != prefersDarkAppearance else {
            return self
        }

        let source = Self.sourceColor(
            fromBackgroundRGB: backgroundRGB,
            prefersDarkAppearance: prefersDarkAppearance
        )
        let background = wantsDarkAppearance
            ? source * Self.darkSourceWeight
                + Self.darkBackgroundFloor * Self.darkFloorWeight
            : source * Self.lightSourceWeight
                + Self.lightBackgroundFloor * Self.lightFloorWeight

        return ArtworkDetailPalette(
            backgroundRGB: meloxClamp(
                background,
                to: wantsDarkAppearance
                    ? Self.darkBackgroundRange
                    : Self.lightBackgroundRange
            ),
            accentRGB: accentRGB,
            prefersDarkAppearance: wantsDarkAppearance
        )
    }

    // 与 ArtworkAccentColorProvider.makeDetailPalette 中的系数保持一致。
    private static let darkSourceWeight = 0.38
    private static let darkBackgroundFloor = SIMD3<Double>(repeating: 0.055)
    private static let darkFloorWeight = 0.62
    private static let lightSourceWeight = 0.30
    private static let lightBackgroundFloor = SIMD3<Double>(repeating: 0.94)
    private static let lightFloorWeight = 0.70

    /// 纯白封面按原公式会算到 0.41 的中灰底，深色模式下仍显得发亮；
    /// 暗色封面在浅色模式下会算到 0.69 的灰底。各自夹到一个观感正确的区间。
    private static let darkBackgroundRange = 0.09...0.26
    private static let lightBackgroundRange = 0.86...0.99

    private static func sourceColor(
        fromBackgroundRGB backgroundRGB: SIMD3<Double>,
        prefersDarkAppearance: Bool
    ) -> SIMD3<Double> {
        let source: SIMD3<Double> = prefersDarkAppearance
            ? (backgroundRGB - darkBackgroundFloor * darkFloorWeight)
                / darkSourceWeight
            : (backgroundRGB - lightBackgroundFloor * lightFloorWeight)
                / lightSourceWeight
        return meloxClampToUnitRange(source)
    }
}

private func meloxClampToUnitRange(
    _ value: SIMD3<Double>
) -> SIMD3<Double> {
    meloxClamp(value, to: 0...1)
}

private func meloxClamp(
    _ value: SIMD3<Double>,
    to range: ClosedRange<Double>
) -> SIMD3<Double> {
    SIMD3<Double>(
        min(max(value.x, range.lowerBound), range.upperBound),
        min(max(value.y, range.lowerBound), range.upperBound),
        min(max(value.z, range.lowerBound), range.upperBound)
    )
}

func filterMusicCollectionTracks(_ tracks: [Song], query: String) -> [Song] {
    let keywords = query.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !keywords.isEmpty else { return tracks }
    return tracks.filter { song in
        song.name.localizedCaseInsensitiveContains(keywords)
            || song.artistText.localizedCaseInsensitiveContains(keywords)
            || (song.album?.name.localizedCaseInsensitiveContains(keywords) ?? false)
    }
}
