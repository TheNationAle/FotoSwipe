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
        VStack(spacing: 12) {
            Text("Da rivedere: \(pending.count)")
            if let a = pending.first {
                Media(asset: a).id(a.localIdentifier)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay(alignment: .top) {
                        if abs(drag.width) > 40 {
                            Text(drag.width > 0 ? "TIENI" : "ELIMINA").font(.largeTitle.bold())
                                .foregroundStyle(drag.width > 0 ? .green : .red)
                        }
                    }
                    .offset(x: drag.width).rotationEffect(.degrees(drag.width / 25))
                    .gesture(DragGesture()
                        .onChanged { drag = $0.translation }
                        .onEnded { v in
                            if abs(v.translation.width) > 100 { decide(a, keep: v.translation.width > 0) }
                            withAnimation { drag = .zero }
                        })
                HStack(spacing: 50) {
                    Button("Elimina", role: .destructive) { decide(a, keep: false) }
                    Button("Tieni") { decide(a, keep: true) }.tint(.green)
                }.buttonStyle(.borderedProminent)
            } else {
                Spacer(); Text("Mese completato 🎉"); Spacer()
            }
            HStack {
                Button("Annulla") {
                    if let x = history.popLast() { lib.kept.remove(x); lib.trash.remove(x) }
                }.disabled(history.isEmpty)
                Spacer()
                NavigationLink("Scartate (\(marked.count))") { GridView(id: id, onlyTrash: true) }
            }
            if !status.isEmpty { Text(status).font(.footnote) }
        }
        .padding()
        .navigationTitle(title(id))
        .toolbar {
            NavigationLink { GridView(id: id, onlyTrash: false) } label: { Image(systemName: "square.grid.3x3") }
            Button { Task { busy = true; status = await export(assets, folder: id) { status = $0 }; busy = false } }
                label: { Image(systemName: "square.and.arrow.down") }.disabled(busy)
        }
    }
    func decide(_ a: PHAsset, keep: Bool) {
        history.append(a.localIdentifier)
        if keep { lib.kept.insert(a.localIdentifier) } else { lib.trash.insert(a.localIdentifier) }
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
                Text("Video (trascina da qui)").padding(8)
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
