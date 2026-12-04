import SwiftUI
import PhotosUI
import Photos

enum WatermarkMode: String, CaseIterable, Identifiable {
    case infoBar = "信息栏"
    case textMark = "文字水印"
    case both = "都要"

    var id: String { rawValue }
}

struct ContentView: View {
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var photo: UIImage?
    @State private var exif = PhotoExif()
    @State private var mode: WatermarkMode = .infoBar
    @State private var showParams = true
    @State private var showGPS = true
    @State private var barDarkText = false
    @State private var logo: UIImage?
    @State private var text: String = "© Kevin"
    @State private var textSize: Double = 0.07
    @State private var opacity: Double = 0.55
    @State private var rotation: Double = 0
    @State private var position: WatermarkPosition = .bottomTrailing
    @State private var useBlackText = false
    @State private var logoScale: Double = 0.22
    @State private var logoOpacity: Double = 0.85
    @State private var logoPosition: WatermarkPosition = .topLeading

    @State private var photoItem: PhotosPickerItem?
    @State private var logoItem: PhotosPickerItem?
    @State private var showPhotoPicker = false
    @State private var showLogoPicker = false
    @State private var savedMessage: String?
    @State private var renderedImage: UIImage?
    @State private var showShare = false

    var body: some View {
        NavigationStack {
            Group {
                if sizeClass == .regular {
                    // iPad / unfolded foldable: preview and controls side by side
                    HStack(alignment: .top, spacing: 20) {
                        preview
                            .frame(maxWidth: .infinity)
                        ScrollView {
                            controls
                        }
                        .frame(width: 360)
                    }
                    .padding()
                } else {
                    // iPhone / folded: stacked
                    ScrollView {
                        VStack(spacing: 18) {
                            preview
                            controls
                        }
                        .padding()
                    }
                }
            }
            .navigationTitle("液态水印")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        exportImage()
                    } label: {
                        Label("导出", systemImage: "square.and.arrow.down")
                    }
                    .disabled(photo == nil)
                }
            }
            .photosPicker(isPresented: $showPhotoPicker, selection: $photoItem, matching: .images)
            .photosPicker(isPresented: $showLogoPicker, selection: $logoItem, matching: .images)
            .onChange(of: photoItem) { _, item in loadPhoto(item) }
            .onChange(of: logoItem) { _, item in load(item, into: \.logo) }
            .alert("完成", isPresented: Binding(
                get: { savedMessage != nil },
                set: { if $0 == false { savedMessage = nil } }
            )) {
                Button("好") { savedMessage = nil }
            } message: {
                Text(savedMessage ?? "")
            }
            .sheet(isPresented: $showShare) {
                if let img = renderedImage {
                    ShareSheet(items: [img])
                }
            }
        }
    }

    private var preview: some View {
        Group {
            if let img = photo {
                WatermarkCanvas(photo: img,
                                exif: exif,
                                showInfoBar: mode == .infoBar || mode == .both,
                                showParams: showParams,
                                showGPS: showGPS,
                                barDarkText: barDarkText,
                                showText: mode == .textMark || mode == .both,
                                text: text,
                                textSize: CGFloat(textSize),
                                opacity: opacity,
                                rotation: rotation,
                                position: position,
                                textColor: useBlackText ? Color.black : Color.white,
                                logo: logo,
                                logoScale: CGFloat(logoScale),
                                logoOpacity: logoOpacity,
                                logoPosition: logoPosition)
                    .aspectRatio(img.size.width / img.size.height, contentMode: .fit)
            } else {
                VStack(spacing: 12) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 44))
                        .foregroundStyle(Color.secondary)
                    Text("先导入一张照片")
                        .foregroundStyle(Color.secondary)
                }
                .frame(maxWidth: .infinity)
                .frame(height: 260)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.18), radius: 12, x: 0, y: 6)
    }

    private var controls: some View {
        VStack(spacing: 16) {
            Button {
                showPhotoPicker = true
            } label: {
                Label(photo == nil ? "导入照片" : "换一张照片", systemImage: "photo.badge.plus")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)

            sectionCard(title: "水印样式", icon: "rectangle.bottomthird.inset.filled") {
                Picker("样式", selection: $mode) {
                    ForEach(WatermarkMode.allCases) { m in
                        Text(m.rawValue).tag(m)
                    }
                }
                .pickerStyle(.segmented)
            }

            if mode == .infoBar || mode == .both {
                sectionCard(title: "玻璃信息栏", icon: "info.circle") {
                    Toggle("显示拍摄参数", isOn: $showParams)
                    Toggle("显示 GPS 坐标", isOn: $showGPS)
                    Toggle("深色文字", isOn: $barDarkText)
                    Text("机型、时间、参数和坐标自动从照片 EXIF 读取。")
                        .font(.footnote)
                        .foregroundStyle(Color.secondary)
                }
            }

            if mode == .textMark || mode == .both {
            sectionCard(title: "文字水印", icon: "textformat") {
                TextField("水印文字", text: $text)
                    .textFieldStyle(.roundedBorder)
                sliderRow(label: "大小", value: $textSize, range: 0.03...0.16)
                sliderRow(label: "透明度", value: $opacity, range: 0.1...1.0)
                sliderRow(label: "旋转", value: $rotation, range: -45...45)
                Toggle("黑色文字", isOn: $useBlackText)
                positionPicker(selection: $position)
            }
            }

            sectionCard(title: "图片水印（可选）", icon: "photo") {
                HStack(spacing: 12) {
                    Button {
                        showLogoPicker = true
                    } label: {
                        Label(logo == nil ? "导入 Logo 图" : "换 Logo 图", systemImage: "photo.badge.plus")
                    }
                    .buttonStyle(.glass)
                    if logo != nil {
                        Button(role: .destructive) {
                            logo = nil
                        } label: {
                            Label("移除", systemImage: "trash")
                        }
                        .buttonStyle(.glass)
                    }
                }
                if logo != nil {
                    sliderRow(label: "Logo 大小", value: $logoScale, range: 0.08...0.5)
                    sliderRow(label: "Logo 透明度", value: $logoOpacity, range: 0.1...1.0)
                    positionPicker(selection: $logoPosition, includeTiled: false)
                }
            }

            HStack(spacing: 12) {
                Button {
                    exportImage()
                } label: {
                    Label("保存到相册", systemImage: "square.and.arrow.down")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .disabled(photo == nil)

                Button {
                    shareImage()
                } label: {
                    Label("分享", systemImage: "square.and.arrow.up")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.glass)
                .disabled(photo == nil)
            }
        }
    }

    @ViewBuilder
    private func sectionCard<Content: View>(title: String, icon: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .glassEffect(in: .rect(cornerRadius: 16))
    }

    @ViewBuilder
    private func sliderRow(label: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        HStack(spacing: 10) {
            Text(label)
                .font(.subheadline)
                .frame(width: 76, alignment: .leading)
            Slider(value: value, in: range)
        }
    }

    @ViewBuilder
    private func positionPicker(selection: Binding<WatermarkPosition>, includeTiled: Bool = true) -> some View {
        let options = includeTiled ? WatermarkPosition.allCases : WatermarkPosition.allCases.filter { $0 != .tiled }
        VStack(alignment: .leading, spacing: 8) {
            Text("位置")
                .font(.subheadline)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 58), spacing: 8)], spacing: 8) {
                ForEach(options) { p in
                    Button {
                        selection.wrappedValue = p
                    } label: {
                        Text(p.rawValue)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(selection.wrappedValue == p ? Color.accentColor.opacity(0.25) : Color.gray.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                            .foregroundStyle(Color.primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                let parsed = ExifReader.read(from: data)
                await MainActor.run {
                    photo = img
                    exif = parsed
                }
            }
        }
    }

    private func load(_ item: PhotosPickerItem?, into keyPath: ReferenceWritableKeyPath<ContentView, UIImage?>) {
        guard let item else { return }
        Task {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                await MainActor.run { self[keyPath: keyPath] = img }
            }
        }
    }

    @MainActor
    private func renderCanvas() -> UIImage? {
        guard let img = photo else { return nil }
        let canvas = WatermarkCanvas(photo: img,
                                     exif: exif,
                                     showInfoBar: mode == .infoBar || mode == .both,
                                     showParams: showParams,
                                     showGPS: showGPS,
                                     barDarkText: barDarkText,
                                     showText: mode == .textMark || mode == .both,
                                     text: text,
                                     textSize: CGFloat(textSize),
                                     opacity: opacity,
                                     rotation: rotation,
                                     position: position,
                                     textColor: useBlackText ? Color.black : Color.white,
                                     logo: logo,
                                     logoScale: CGFloat(logoScale),
                                     logoOpacity: logoOpacity,
                                     logoPosition: logoPosition)
            .frame(width: img.size.width, height: img.size.height)
        let renderer = ImageRenderer(content: canvas)
        renderer.scale = 1
        return renderer.uiImage
    }

    private func exportImage() {
        guard let img = renderCanvas() else {
            savedMessage = "导出失败，请重试。"
            return
        }
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            DispatchQueue.main.async {
                if status == .authorized || status == .limited {
                    UIImageWriteToSavedPhotosAlbum(img, nil, nil, nil)
                    savedMessage = "已按原图分辨率保存到相册。"
                } else {
                    savedMessage = "没有相册写入权限，请在系统设置里允许。"
                }
            }
        }
    }

    private func shareImage() {
        guard let img = renderCanvas() else { return }
        renderedImage = img
        showShare = true
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
