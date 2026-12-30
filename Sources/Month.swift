import SwiftUI
import Photos
import PhotosUI
import AVKit

struct MonthView: View {
    @EnvironmentObject var lib: Library
    let id: String
    @State private var drag = CGSize.zero
    @State private var history: [String] = []
    @State private var status = ""
    @State private var busy = false

    var assets: [PHAsset] { lib.months.first { $0.id == id }?.assets ?? [] }
    var pending: [PHAsset] { assets.filter { !lib.kept.contains($0.localIdentifier) && !lib.trash.contains($0.localIdentifier) } }
    var marked: [PHAsset] { assets.filter { lib.trash.contains($0.localIdentifier) } }

    var body: some View {
        VStack(spacing: 14) {
            ProgressView(value: Double(assets.count - pending.count), total: Double(max(assets.count, 1))).tint(.indigo)
            Text("Da rivedere: \(pending.count)").font(.subheadline).foregroundStyle(.secondary)
            if let a = pending.first {
                Media(asset: a).id(a.localIdentifier)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .stroke(drag.width > 40 ? .green : drag.width < -40 ? .red : kind(a).color, lineWidth: 4))
                    .overlay(alignment: .topLeading) {
                        if !kind(a).label.isEmpty {
                            Label(kind(a).label, systemImage: kind(a).icon).font(.headline).foregroundStyle(.white)
                                .padding(.horizontal, 14).padding(.vertical, 8)
                                .background(kind(a).color, in: Capsule()).padding(14).allowsHitTesting(false)
                        }
                    }
                    .overlay {
                        if abs(drag.width) > 40 {
                            Text(drag.width > 0 ? "TIENI" : "ELIMINA").font(.largeTitle.bold()).foregroundStyle(.white)
                                .padding().background(drag.width > 0 ? .green : .red, in: Capsule())
                        }
                    }
                    .overlay(alignment: .bottomTrailing) {
                        if a.isFavorite {
                            Image(systemName: "heart.fill").font(.title).foregroundStyle(.white)
                                .shadow(radius: 3).padding(16).allowsHitTesting(false)
                        }
                    }
                    .shadow(radius: 14, y: 8)
                    .offset(x: drag.width).rotationEffect(.degrees(drag.width / 25))
                    .transition(.scale(scale: 0.9).combined(with: .opacity))
                    .gesture(DragGesture()
                        .onChanged { drag = $0.translation }
                        .onEnded { v in
                            if abs(v.translation.width) > 100 { decide(a, keep: v.translation.width > 0) }
                            withAnimation(.spring()) { drag = .zero }
                        })
                HStack {
                    peek(previousKept(a), "Prima")
                    Spacer()
                    round("trash.fill", .red) { decide(a, keep: false) }
                    round("arrow.uturn.backward", .gray) { undo() }
                    round("heart.fill", .green) { decide(a, keep: true) }
                    Spacer()
                    peek(pending.dropFirst().first, "Dopo")
                }
            } else {
                Spacer(); Text("Mese completato 🎉").font(.title.bold()); Spacer()
                Button("Annulla ultima scelta") { undo() }.disabled(history.isEmpty)
            }
            NavigationLink("Scartate (\(marked.count))") { GridView(id: id, onlyTrash: true) }
            if !status.isEmpty { Text(status).font(.footnote) }
        }
        .padding()
        .background(Backdrop())
        .navigationBarTitleDisplayMode(.inline)
        .navigationTitle(title(id))
        .toolbar {
            NavigationLink { GridView(id: id, onlyTrash: false) } label: { Image(systemName: "square.grid.3x3") }
            Button { Task { busy = true; status = await export(assets, folder: id) { status = $0 }; busy = false } }
                label: { Image(systemName: "square.and.arrow.down") }.disabled(busy)
        }
    }
    func decide(_ a: PHAsset, keep: Bool) {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        history.append(a.localIdentifier)
        withAnimation(.spring()) {
            if keep { lib.kept.insert(a.localIdentifier) } else { lib.trash.insert(a.localIdentifier) }
        }
    }
    func undo() {
        guard let x = history.popLast() else { return }
        withAnimation(.spring()) { lib.kept.remove(x); lib.trash.remove(x) }
    }
    func previousKept(_ a: PHAsset) -> PHAsset? {
        guard let i = assets.firstIndex(of: a) else { return nil }
        return assets[..<i].last { !lib.trash.contains($0.localIdentifier) }
    }
    func kind(_ a: PHAsset) -> (label: String, icon: String, color: Color) {
        if a.mediaType == .video { return ("VIDEO", "video.fill", .orange) }
        if a.mediaSubtypes.contains(.photoLive) { return ("LIVE · tieni premuto", "livephoto", .yellow.opacity(0.85)) }
        return ("", "", .clear)
    }
    func peek(_ a: PHAsset?, _ text: String) -> some View {
        VStack(spacing: 2) {
            Color.gray.opacity(0.2).frame(width: 56, height: 56)
                .overlay { if let a { Thumb(asset: a).id(a.localIdentifier) } }
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            Text(text).font(.caption2)
        }
    }
    func round(_ icon: String, _ color: Color, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.title2).foregroundStyle(color)
                .frame(width: 54, height: 54).background(.regularMaterial, in: Circle()).shadow(radius: 4)
        }
    }
}

struct GridView: View {
    @EnvironmentObject var lib: Library
    let id: String
    let onlyTrash: Bool
    var assets: [PHAsset] {
        (lib.months.first { $0.id == id }?.assets ?? []).filter { !onlyTrash || lib.trash.contains($0.localIdentifier) }
    }
    var body: some View {
        ScrollView {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 3), spacing: 2) {
                ForEach(assets, id: \.localIdentifier) { a in
                    Color.clear.aspectRatio(1, contentMode: .fit)
                        .overlay { Thumb(asset: a) }.clipped()
                        .onTapGesture { if onlyTrash { lib.trash.remove(a.localIdentifier) } }
                }
            }
        }
        .navigationTitle(onlyTrash ? "Tocca per recuperare" : title(id))
        .toolbar {
            if onlyTrash {
                Button("Elimina tutte", role: .destructive) { Task { await lib.delete(assets) } }.disabled(assets.isEmpty)
            }
        }
    }
}

struct Thumb: View {
    let asset: PHAsset
    var fit = false
    @State private var image: UIImage?
    var body: some View {
        Group {
            if let image { Image(uiImage: image).resizable().aspectRatio(contentMode: fit ? .fit : .fill) }
            else { ProgressView() }
        }
        .onAppear {
            let o = PHImageRequestOptions(); o.deliveryMode = .opportunistic; o.isNetworkAccessAllowed = true
            let s: CGFloat = fit ? 1600 : 300
            PHImageManager.default().requestImage(for: asset, targetSize: CGSize(width: s, height: s),
                contentMode: .aspectFit, options: o) { img, _ in if let img { image = img } }
        }
    }
}

struct Media: View {
    let asset: PHAsset
    @State private var player: AVPlayer?
    var body: some View {
        if asset.mediaType == .video {
            VStack {
                if let player { VideoPlayer(player: player) } else { Thumb(asset: asset, fit: true) }
                Text("Trascina qui per scegliere").foregroundStyle(.white).padding(10)
            }
            .contentShape(Rectangle())
            .onAppear {
                PHImageManager.default().requestPlayerItem(forVideo: asset, options: nil) { item, _ in
                    DispatchQueue.main.async { if let item { player = AVPlayer(playerItem: item) } }
                }
            }
            .onDisappear { player?.pause() }
        } else if asset.mediaSubtypes.contains(.photoLive) {
            LiveView(asset: asset)
        } else {
            Thumb(asset: asset, fit: true)
        }
    }
}

struct LiveView: UIViewRepresentable {
    let asset: PHAsset
    func makeUIView(context: Context) -> PHLivePhotoView {
        let v = PHLivePhotoView(); v.contentMode = .scaleAspectFit
        v.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        v.setContentCompressionResistancePriority(.defaultLow, for: .vertical)
        PHImageManager.default().requestLivePhoto(for: asset, targetSize: CGSize(width: 1600, height: 1600),
            contentMode: .aspectFit, options: nil) { p, _ in v.livePhoto = p }
        return v
    }
    func updateUIView(_ v: PHLivePhotoView, context: Context) {}
}
