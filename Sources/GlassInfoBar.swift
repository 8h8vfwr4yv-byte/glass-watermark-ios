import SwiftUI

/// Frosted-glass info bar pinned to the bottom of the photo:
/// device model + date on the left, Apple logo + EXIF params + GPS on the right.
struct GlassInfoBar: View {
    var exif: PhotoExif
    var showParams: Bool
    var showGPS: Bool
    var darkText: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let barHeight = w * 0.085
            VStack {
                Spacer()
                bar(width: w, height: barHeight)
                    .padding(.horizontal, w * 0.02)
                    .padding(.bottom, w * 0.018)
            }
        }
    }

    @ViewBuilder
    private func bar(width w: CGFloat, height h: CGFloat) -> some View {
        let fg = darkText ? Color.black : Color.white
        HStack(spacing: w * 0.02) {
            VStack(alignment: .leading, spacing: h * 0.06) {
                Text(exif.model.isEmpty ? "iPhone" : exif.model)
                    .font(.system(size: h * 0.3, weight: .semibold, design: .rounded))
                    .foregroundStyle(fg)
                if exif.dateText.isEmpty == false {
                    Text(exif.dateText)
                        .font(.system(size: h * 0.22, weight: .regular, design: .rounded))
                        .foregroundStyle(fg.opacity(0.85))
                }
            }
            Spacer()
            Image(systemName: "apple.logo")
                .font(.system(size: h * 0.42))
                .foregroundStyle(fg)
            Rectangle()
                .fill(fg.opacity(0.5))
                .frame(width: max(1, w * 0.0015), height: h * 0.62)
            VStack(alignment: .leading, spacing: h * 0.06) {
                if showParams && exif.paramsText.isEmpty == false {
                    Text(exif.paramsText)
                        .font(.system(size: h * 0.22, weight: .medium, design: .rounded))
                        .foregroundStyle(fg)
                }
                if showGPS && exif.gpsText.isEmpty == false {
                    Text(exif.gpsText)
                        .font(.system(size: h * 0.22, weight: .regular, design: .rounded))
                        .foregroundStyle(fg.opacity(0.85))
                }
            }
        }
        .padding(.horizontal, w * 0.03)
        .frame(height: h)
        .background(
            RoundedRectangle(cornerRadius: h * 0.5, style: .continuous)
                .fill(
                    LinearGradient(colors: [Color.white.opacity(darkText ? 0.45 : 0.3),
                                            Color.white.opacity(darkText ? 0.3 : 0.18)],
                                   startPoint: .top, endPoint: .bottom)
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: h * 0.5, style: .continuous)
                .stroke(Color.white.opacity(0.55), lineWidth: max(1, w * 0.0012))
        )
        .shadow(color: Color.black.opacity(0.18), radius: w * 0.006, x: 0, y: w * 0.002)
    }
}
