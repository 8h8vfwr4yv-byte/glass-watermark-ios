import SwiftUI

enum WatermarkPosition: String, CaseIterable, Identifiable {
    case topLeading = "左上"
    case top = "中上"
    case topTrailing = "右上"
    case leading = "左中"
    case center = "居中"
    case trailing = "右中"
    case bottomLeading = "左下"
    case bottom = "中下"
    case bottomTrailing = "右下"
    case tiled = "平铺"

    var id: String { rawValue }

    var alignment: Alignment {
        switch self {
        case .topLeading: return .topLeading
        case .top: return .top
        case .topTrailing: return .topTrailing
        case .leading: return .leading
        case .center: return .center
        case .trailing: return .trailing
        case .bottomLeading: return .bottomLeading
        case .bottom: return .bottom
        case .bottomTrailing: return .bottomTrailing
        case .tiled: return .center
        }
    }
}

/// Photo with watermark composited on top. Used for preview and export.
struct WatermarkCanvas: View {
    var photo: UIImage
    var exif: PhotoExif
    var showInfoBar: Bool
    var showParams: Bool
    var showGPS: Bool
    var barDarkText: Bool
    var showText: Bool
    var text: String
    var textSize: CGFloat      // fraction of photo width
    var opacity: Double
    var rotation: Double       // degrees
    var position: WatermarkPosition
    var textColor: Color
    var logo: UIImage?
    var logoScale: CGFloat     // fraction of photo width
    var logoOpacity: Double
    var logoPosition: WatermarkPosition

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()
                if showText {
                    if position == .tiled {
                        tiledText(width: w, height: h)
                    } else if text.isEmpty == false {
                        singleText(width: w, height: h)
                    }
                }
                if showInfoBar {
                    GlassInfoBar(exif: exif, showParams: showParams, showGPS: showGPS, darkText: barDarkText)
                }
                if let logoImg = logo {
                    logoView(logoImg, width: w, height: h)
                }
            }
        }
    }

    @ViewBuilder
    private func singleText(width w: CGFloat, height h: CGFloat) -> some View {
        Text(text)
            .font(.system(size: w * textSize, weight: .bold, design: .rounded))
            .foregroundStyle(textColor.opacity(opacity))
            .shadow(color: Color.black.opacity(0.25 * opacity), radius: w * 0.004, x: 0, y: w * 0.002)
            .rotationEffect(.degrees(rotation))
            .padding(w * 0.04)
            .frame(width: w, height: h, alignment: position.alignment)
    }

    @ViewBuilder
    private func tiledText(width w: CGFloat, height h: CGFloat) -> some View {
        let stepX = w * 0.42
        let stepY = h * 0.2
        ZStack {
            ForEach(0..<6, id: \.self) { row in
                ForEach(0..<4, id: \.self) { col in
                    Text(text)
                        .font(.system(size: w * textSize, weight: .bold, design: .rounded))
                        .foregroundStyle(textColor.opacity(opacity))
                        .rotationEffect(.degrees(rotation == 0 ? -30 : rotation))
                        .position(x: CGFloat(col) * stepX + stepX * 0.5 + (row % 2 == 0 ? 0 : stepX * 0.5),
                                  y: CGFloat(row) * stepY + stepY * 0.5)
                }
            }
        }
        .frame(width: w, height: h)
        .clipped()
    }

    @ViewBuilder
    private func logoView(_ img: UIImage, width w: CGFloat, height h: CGFloat) -> some View {
        let logoW = w * logoScale
        let aspect = img.size.height / max(img.size.width, 1)
        Image(uiImage: img)
            .resizable()
            .scaledToFit()
            .frame(width: logoW, height: logoW * aspect)
            .opacity(logoOpacity)
            .padding(w * 0.04)
            .frame(width: w, height: h, alignment: logoPosition.alignment)
    }
}
